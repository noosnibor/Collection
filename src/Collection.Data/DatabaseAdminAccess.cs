using Dapper;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using System.Data;

namespace Collection.Data;

#region Contract

/// <summary>The rows returned by a query typed on the Database Admin page.</summary>
/// <param name="Columns">Column names, in order.</param>
/// <param name="Rows">One array per row, in the same order as <paramref name="Columns"/>. A null is a database NULL.</param>
/// <param name="Truncated">True when there were more rows than the limit and the rest were not read.</param>
public sealed record QueryResult(IReadOnlyList<string> Columns, IReadOnlyList<object?[]> Rows, bool Truncated);

/// <summary>Data access that only the Database Admin page needs: read-only queries and the long-running delete.</summary>
public interface IDatabaseAdminAccess
{
    /// <summary>
    /// Runs a query as a database user that can only read, and returns at most <paramref name="maxRows"/> rows.
    /// </summary>
    Task<QueryResult> QueryReadOnlyAsync(string sql, int maxRows, TimeSpan timeout, CancellationToken cancellationToken = default);

    /// <summary>Runs a stored procedure that may take longer than the normal 30 seconds and returns its single value.</summary>
    Task<T?> ExecuteProcedureAsync<T>(string procedure, object parameters, TimeSpan timeout);
}

#endregion

public class DatabaseAdminAccess(IConfiguration configuration) : IDatabaseAdminAccess
{
    #region Constants

    /// <summary>
    /// The database user that queries run as. It has no login and can only read; it is created by
    /// Database/Scripts/DatabaseAdmin_Setup.sql.
    /// </summary>
    public const string ReaderUser = "PortalQueryReader";

    /// <summary>Text shown in place of file / recording data, which is never read into memory.</summary>
    private const string BinaryPlaceholder = "(binary data)";

    #endregion

    #region Private Fields

    private readonly string __connectionString = configuration.GetConnectionString("DefaultConnection")
        ?? throw new InvalidOperationException("DefaultConnection is missing.");

    #endregion

    #region Read-only Query

    /// <inheritdoc />
    public async Task<QueryResult> QueryReadOnlyAsync(string sql, int maxRows, TimeSpan timeout,
                                                      CancellationToken cancellationToken = default)
    {
        // Pooling is off because the connection permanently becomes the read-only user below:
        // it must be thrown away afterwards and never handed to the rest of the application.
        // Automatic reconnect is off because a new connection would no longer be the read-only user.
        var builder = new SqlConnectionStringBuilder(__connectionString) { Pooling = false, ConnectRetryCount = 0 };

        // The command timeout only covers each wait for the server, so this also limits the total time.
        using var limit = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
        limit.CancelAfter(timeout);

        await using var connection = new SqlConnection(builder.ConnectionString);

        try
        {
            await connection.OpenAsync(limit.Token);

            // From here on this connection can only read. NO REVERT means nothing in the query can switch it back.
            // If the user does not exist this fails, and the query is never sent.
            await using (var impersonate = connection.CreateCommand())
            {
                impersonate.CommandText = $"EXECUTE AS USER = N'{ReaderUser}' WITH NO REVERT;";
                await impersonate.ExecuteNonQueryAsync(limit.Token);
            }

            await using var command = connection.CreateCommand();
            command.CommandText = sql;
            command.CommandTimeout = (int)timeout.TotalSeconds;

            // SequentialAccess lets large binary columns be skipped instead of loaded.
            await using var reader = await command.ExecuteReaderAsync(CommandBehavior.SequentialAccess, limit.Token);

            var columns = Enumerable.Range(0, reader.FieldCount)
                .Select(i => string.IsNullOrEmpty(reader.GetName(i)) ? $"Column {i + 1}" : reader.GetName(i))
                .ToList();

            var rows = new List<object?[]>();
            var truncated = false;

            while (await reader.ReadAsync(limit.Token))
            {
                if (rows.Count == maxRows)
                {
                    truncated = true;
                    command.Cancel();   // tell the server to stop sending the rest
                    break;
                }

                var row = new object?[reader.FieldCount];
                for (var i = 0; i < row.Length; i++)
                {
                    if (await reader.IsDBNullAsync(i, limit.Token)) row[i] = null;
                    else if (reader.GetFieldType(i) == typeof(byte[])) row[i] = BinaryPlaceholder;
                    else row[i] = reader.GetValue(i);
                }
                rows.Add(row);
            }

            return new QueryResult(columns, rows, truncated);
        }
        // SqlClient reports a cancelled command as a SqlException, so ask our own token what happened.
        catch (Exception ex) when (limit.IsCancellationRequested && ex is SqlException or OperationCanceledException)
        {
            cancellationToken.ThrowIfCancellationRequested();   // the page was closed
            throw new TimeoutException($"The query was stopped after {timeout.TotalSeconds:0} seconds.", ex);
        }
    }

    #endregion

    #region Long-running Procedure

    /// <inheritdoc />
    public async Task<T?> ExecuteProcedureAsync<T>(string procedure, object parameters, TimeSpan timeout)
    {
        await using var connection = new SqlConnection(__connectionString);

        // The procedure opens and commits its own transaction.
        return await connection.ExecuteScalarAsync<T>(new CommandDefinition(
            procedure, parameters, commandTimeout: (int)timeout.TotalSeconds, commandType: CommandType.StoredProcedure));
    }

    #endregion
}
