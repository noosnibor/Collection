namespace Collection.Library.Service;

#region Catalog Records

/// <summary>A table shown on the Database Admin page, with the query that clicking it starts.</summary>
public record AdminTable(string Name, string Label, string StarterQuery);

/// <summary>A set of tables that is always deleted together.</summary>
/// <param name="Key">Identifies the group in code.</param>
/// <param name="NeededToSignIn">True when nobody in the User module can sign in once this group is empty.</param>
public record AdminRecordGroup(string Key, string Label, string Description, bool NeededToSignIn, string[] Tables);

#endregion

/// <summary>
/// The tables and record groups the Database Admin page knows about. tblAdminAudit is not listed
/// because the history can never be deleted. Keep the groups in step with sp_DeleteAllRecords.
/// </summary>
public static class DatabaseAdminCatalog
{
    #region Group Keys

    public const string Collections = "collections";
    public const string Periods = "periods";
    public const string Snapshots = "snapshots";
    public const string Setup = "setup";
    public const string Users = "users";

    #endregion

    #region Cached Lists

    private static readonly AdminTable[] __tables =
    [
        new("tblCollection", "Collections", """
            SELECT TOP 100 fdtmTransactionDate, fstrFirstname, fstrLastname,
                   fcurAmount, fstrCurrencyKey, fstrLocationKey
            FROM dbo.tblCollection
            WHERE flngVer = 0
            ORDER BY fdtmTransactionDate DESC
            """),
        new("tblPeriod", "Financial periods", All("tblPeriod")),
        new("tblPeriodAudit", "Period history", All("tblPeriodAudit")),
        new("tblCollectionType", "Collection types", Current("tblCollectionType")),
        new("tblMemberType", "Member types", Current("tblMemberType")),
        new("tblPaymentType", "Payment types", Current("tblPaymentType")),
        new("tblCurrency", "Currencies", Current("tblCurrency")),
        new("tblLocation", "Locations", Current("tblLocation")),

        // The columns are listed because SELECT * would include the password, which the query user may not read.
        new("tblUser", "Users", """
            SELECT TOP 100 fstrUsername, fstrFirstname, fstrLastname, fstrEmailAddress,
                   fstrLocationKey, flngRoleKey, fblnActive, fdtmStart, fdtmEnd
            FROM dbo.tblUser
            WHERE flngVer = 0
            ORDER BY fstrUsername
            """),
        new("tblPermission", "Permissions", All("tblPermission")),
        new("tblSnapshotSession", "Snapshot visits", All("tblSnapshotSession")),
        new("tblSnapshotMarker", "Snapshot timeline", All("tblSnapshotMarker")),
        new("tblSnapshotChunk", "Snapshot data", All("tblSnapshotChunk"))
    ];

    private static readonly AdminRecordGroup[] __groups =
    [
        new(Collections, "Collections", "Every giving record, with its edit history", false, ["tblCollection"]),
        new(Periods, "Financial periods", "Closed months, quarters and years", false, ["tblPeriod", "tblPeriodAudit"]),
        new(Snapshots, "Snapshot recordings", "Recorded visits and timelines", false,
            ["tblSnapshotSession", "tblSnapshotMarker", "tblSnapshotChunk"]),

        // Signing in looks up the user's location and currency, so emptying these locks everyone out too.
        new(Setup, "Setup lists", "Types, currencies and locations", true,
            ["tblCollectionType", "tblMemberType", "tblPaymentType", "tblCurrency", "tblLocation"]),
        new(Users, "Users and permissions", "Sign-ins and what each role can do", true, ["tblUser", "tblPermission"])
    ];

    #endregion

    #region Public Accessors

    /// <summary>Every table that can be queried from the side list, in display order.</summary>
    public static IReadOnlyList<AdminTable> GetTables() => __tables;

    /// <summary>Every group that can be deleted, in display order.</summary>
    public static IReadOnlyList<AdminRecordGroup> GetGroups() => __groups;

    #endregion

    #region Private Helpers

    private static string All(string table) => $"SELECT TOP 100 *\nFROM dbo.{table}";

    /// <summary>Version 0 is the current record; higher versions are the edit history.</summary>
    private static string Current(string table) => $"SELECT TOP 100 *\nFROM dbo.{table}\nWHERE flngVer = 0";

    #endregion
}
