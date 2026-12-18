using Collection.Data;
using Collection.Library.Model;
using Collection.Library.Repository;
using Collection.Library.Service;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;

namespace Collection.Web.Components.Services;

#region Contract

/// <summary>Everything the Database Admin page shows when it opens.</summary>
public sealed record DatabaseOverview(string Database,
                                      IReadOnlyDictionary<string, long> Counts,
                                      IReadOnlyList<AdminAuditModel> Activity,
                                      DateTime? LastCleared);

/// <summary>The result of a query, or the reason there is none.</summary>
public sealed record QueryOutcome(QueryResult? Result, string? Error);

/// <summary>
/// The only way into the Database Admin features. Every method checks again that the user is a System Admin,
/// so nothing depends on the page or the menu having hidden itself.
/// </summary>
public interface IDatabaseAdminService
{
    /// <summary>True when this site allows records to be deleted (see <see cref="DatabaseAdminOptions"/>).</summary>
    bool CanDelete { get; }

    /// <summary>True when the built-in System Admin is set up, so someone can still sign in after users are deleted.</summary>
    bool HasBuiltInAdmin { get; }

    Task<DatabaseOverview> GetOverview(CancellationToken cancellationToken = default);
    Task<QueryOutcome> RunQuery(string? sql, CancellationToken cancellationToken = default);
    Task<ToastMessageModel> DeleteRecords(IReadOnlyCollection<string> groups, string database, string reason, string password,
                                          CancellationToken cancellationToken = default);
}

#endregion

public class DatabaseAdminService(IDatabaseAdminRepository repository,
                                  IAuthService authService,
                                  UserSessionService session,
                                  IOptionsSnapshot<DatabaseAdminOptions> options,
                                  IOptions<SystemAdminOptions> systemAdminOptions,
                                  ILogger<DatabaseAdminService> logger) : IDatabaseAdminService
{
    #region Constants

    private const int ActivityRows = 8;
    private const string NotAllowed = "Only a System Admin can do this.";
    private const string NotSetUp = "The Database Admin setup has not been run on this database yet. "
                                  + "Publish the database project, then run Scripts/DatabaseAdmin_Setup.sql.";

    #endregion

    #region Private Fields

    private readonly IDatabaseAdminRepository __repository = repository;
    private readonly IAuthService __authService = authService;
    private readonly UserSessionService __session = session;
    private readonly DatabaseAdminOptions __options = options.Value;
    private readonly SystemAdminOptions __systemAdmin = systemAdminOptions.Value;
    private readonly ILogger<DatabaseAdminService> __logger = logger;

    #endregion

    #region Properties

    /// <inheritdoc />
    public bool CanDelete => __options.AllowDelete;

    /// <inheritdoc />
    public bool HasBuiltInAdmin => __systemAdmin.IsConfigured;

    /// <summary>The name written to the history.</summary>
    private string Who => __session.Username ?? string.Empty;

    private bool IsAllowed => __session.IsAuthenticated && __session.IsSystemAdmin && Who.Length > 0;

    #endregion

    #region Overview

    /// <inheritdoc />
    public async Task<DatabaseOverview> GetOverview(CancellationToken cancellationToken = default)
    {
        if (!IsAllowed) throw new UnauthorizedAccessException(NotAllowed);

        try
        {
            var counts = await __repository.SelectTableCounts(cancellationToken);
            var activity = await __repository.SelectAudit(ActivityRows, cancellationToken: cancellationToken);
            var lastDelete = await __repository.SelectAudit(1, "DELETE", cancellationToken);

            return new DatabaseOverview(
                counts.FirstOrDefault()?.fstrDatabase ?? string.Empty,
                counts.ToDictionary(c => c.fstrTable ?? string.Empty, c => c.flngRecords, StringComparer.OrdinalIgnoreCase),
                activity,
                lastDelete.FirstOrDefault()?.fdtmWhen);
        }
        catch (SqlException ex) when (IsMissingSetup(ex))
        {
            throw new InvalidOperationException(NotSetUp, ex);
        }
    }

    #endregion

    #region Run Query

    /// <inheritdoc />
    public async Task<QueryOutcome> RunQuery(string? sql, CancellationToken cancellationToken = default)
    {
        if (!IsAllowed) return new(null, NotAllowed);

        if (ReadOnlyQueryValidator.Validate(sql) is { } problem) return new(null, problem);

        try
        {
            return new(await __repository.RunQuery(sql!.Trim(), Who, __session.IsBuiltInSystemAdmin, cancellationToken), null);
        }
        catch (OperationCanceledException) { throw; }
        catch (TimeoutException ex) { return new(null, ex.Message + " Add a WHERE or a smaller TOP and try again."); }
        catch (SqlException ex)
        {
            __logger.LogWarning(ex, "Database Admin query by {Username} failed", Who);

            return new(null, ex.Number switch
            {
                229 or 230 when ex.Message.Contains("fstrPassword", StringComparison.OrdinalIgnoreCase)
                    => "Passwords cannot be read. List the columns you need instead of using *.",
                229 or 230 => "This page can only read the portal's own tables.",
                -2 => "The query took too long and was stopped. Add a WHERE or a smaller TOP and try again.",
                _ when IsMissingSetup(ex) => NotSetUp,
                _ => ex.Message   // the System Admin needs the database's own words to fix a typing mistake
            });
        }
    }

    #endregion

    #region Delete Records

    /// <inheritdoc />
    public async Task<ToastMessageModel> DeleteRecords(IReadOnlyCollection<string> groups, string database, string reason, string password,
                                                       CancellationToken cancellationToken = default)
    {
        // 1. Who, and is it switched on for this site? -------------------------------
        if (!IsAllowed) return Failed(NotAllowed);
        if (!CanDelete) return Failed("Deleting is switched off on this site.");

        // 2. What ---------------------------------------------------------------------
        var chosen = DatabaseAdminCatalog.GetGroups().Where(g => groups.Contains(g.Key)).ToList();
        if (chosen.Count == 0) return Failed("Choose what to delete first.");

        // Never let the last way in be deleted.
        if (chosen.Any(g => g.NeededToSignIn) && !HasBuiltInAdmin)
            return Failed("Set up the built-in System Admin on the server first. Without it, nobody could sign in afterwards.");

        // 3. Is it really them? -------------------------------------------------------
        if (!await __authService.ConfirmPassword(password, cancellationToken))
        {
            __logger.LogWarning("Database Admin delete refused: wrong password for {Username}", Who);
            return Failed("That password is not correct. Nothing was deleted.");
        }

        // 4. Delete. The stored procedure checks the role, database name and reason again. -------------
        var names = string.Join(", ", chosen.Select(g => g.Label));
        try
        {
            __logger.LogWarning("Database Admin delete started by {Username}: {Groups}", Who, names);

            var removed = await __repository.DeleteAllRecords([.. chosen.Select(g => g.Key)], database, reason.Trim(), Who,
                                                              __session.IsBuiltInSystemAdmin);

            __logger.LogWarning("Database Admin delete finished for {Username}: {Records} records", Who, removed);
            return new() { ToastType = ToastTypeModel.Success, Message = $"{removed:N0} records deleted" };
        }
        catch (SqlException ex)
        {
            __logger.LogError(ex, "Database Admin delete by {Username} failed", Who);

            return Failed(ex.Number switch
            {
                >= 51000 and < 52000 => ex.Message,   // our own readable messages
                _ when IsMissingSetup(ex) => NotSetUp,
                // The connection may have dropped after the database finished, so do not claim either way.
                _ => "The delete did not finish normally. Check the record counts and the recent activity before trying again."
            });
        }
    }

    #endregion

    #region Private Helpers

    private static ToastMessageModel Failed(string message) => new() { ToastType = ToastTypeModel.Danger, Message = message };

    /// <summary>2812 / 208: procedure or table missing. 15517: the read-only user is missing.</summary>
    private static bool IsMissingSetup(SqlException ex) =>
        ex.Number is 2812 or 15517 || (ex.Number == 208 && ex.Message.Contains("tblAdminAudit", StringComparison.OrdinalIgnoreCase));

    #endregion
}
