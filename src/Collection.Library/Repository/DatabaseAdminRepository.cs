using Collection.Data;
using Collection.Library.Model;
using Collection.Library.Service;
using Dapper;
using System.Data;
using static Collection.Library.Repository.RepositoryHelper;

namespace Collection.Library.Repository;

#region Contract

/// <summary>Data access for the Database Admin page.</summary>
/// <remarks>Pages must go through <c>DatabaseAdminService</c>, which checks that the user is a System Admin first.</remarks>
public interface IDatabaseAdminRepository
{
    /// <summary>The number of records in every table, and the name of the database.</summary>
    Task<List<TableCountModel>> SelectTableCounts(CancellationToken cancellationToken = default);

    /// <summary>The latest history lines. <paramref name="action"/> is QUERY, DELETE or null for both.</summary>
    Task<List<AdminAuditModel>> SelectAudit(int top, string? action = null, CancellationToken cancellationToken = default);

    /// <summary>Records the query in the history, then runs it as a user that can only read.</summary>
    Task<QueryResult> RunQuery(string sql, string who, bool builtInAdmin, CancellationToken cancellationToken = default);

    /// <summary>Deletes every record in the chosen groups, all or nothing, and returns how many were removed.</summary>
    Task<long> DeleteAllRecords(IReadOnlyCollection<string> groups, string database, string reason, string who, bool builtInAdmin);
}

#endregion

public class DatabaseAdminRepository(IDataAccess dataAccess, IDatabaseAdminAccess adminAccess) : IDatabaseAdminRepository
{
    #region Constants

    /// <summary>Most rows one query may return.</summary>
    public const int MaxRows = 1000;

    /// <summary>Longest one query may run.</summary>
    public static readonly TimeSpan QueryTimeout = TimeSpan.FromSeconds(30);

    /// <summary>Emptying large tables on a small Azure plan can take a while.</summary>
    private static readonly TimeSpan __deleteTimeout = TimeSpan.FromMinutes(5);

    #endregion

    #region Private Fields

    private readonly IDataAccess __dataAccess = dataAccess;
    private readonly IDatabaseAdminAccess __adminAccess = adminAccess;

    #endregion

    #region Query Operations

    /// <inheritdoc />
    public async Task<List<TableCountModel>> SelectTableCounts(CancellationToken cancellationToken = default) =>
        AsSafeList(await __dataAccess.QueryAsync<TableCountModel>(
            "dbo.sp_SelectTableCount", CommandType.StoredProcedure, cancellationToken: cancellationToken));

    /// <inheritdoc />
    public async Task<List<AdminAuditModel>> SelectAudit(int top, string? action = null, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@flngTop", top);
        parameters.Add("@fstrAction", action);

        return AsSafeList(await __dataAccess.QueryAsync<AdminAuditModel>(
            "dbo.sp_SelectAdminAudit", CommandType.StoredProcedure, parameters, cancellationToken));
    }

    /// <inheritdoc />
    public async Task<QueryResult> RunQuery(string sql, string who, bool builtInAdmin, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@fstrDetail", sql);
        parameters.Add("@fstrWho", who);
        parameters.Add("@fdtmWhen", DateTime.UtcNow);
        parameters.Add("@fblnSystemAdmin", builtInAdmin);

        // First, on purpose: it refuses anyone who is no longer a System Admin, and no query runs unrecorded.
        await WithCancellation(
            __dataAccess.ExecuteAsync("dbo.sp_AddAdminAudit", CommandType.StoredProcedure, parameters),
            cancellationToken);

        return await __adminAccess.QueryReadOnlyAsync(sql, MaxRows, QueryTimeout, cancellationToken);
    }

    #endregion

    #region Command Operations

    /// <inheritdoc />
    public Task<long> DeleteAllRecords(IReadOnlyCollection<string> groups, string database, string reason, string who, bool builtInAdmin)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@fblnCollections", groups.Contains(DatabaseAdminCatalog.Collections));
        parameters.Add("@fblnPeriods", groups.Contains(DatabaseAdminCatalog.Periods));
        parameters.Add("@fblnSnapshots", groups.Contains(DatabaseAdminCatalog.Snapshots));
        parameters.Add("@fblnSetup", groups.Contains(DatabaseAdminCatalog.Setup));
        parameters.Add("@fblnUsers", groups.Contains(DatabaseAdminCatalog.Users));
        parameters.Add("@fstrDatabase", database);
        parameters.Add("@fstrReason", reason);
        parameters.Add("@fstrWho", who);
        parameters.Add("@fdtmWhen", DateTime.UtcNow);
        parameters.Add("@fblnSystemAdmin", builtInAdmin);

        // No cancellation token: once confirmed it either finishes or fails as a whole, even if the browser is closed.
        return __adminAccess.ExecuteProcedureAsync<long>("dbo.sp_DeleteAllRecords", parameters, __deleteTimeout);
    }

    #endregion
}
