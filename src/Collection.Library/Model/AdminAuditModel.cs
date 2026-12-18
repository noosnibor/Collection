namespace Collection.Library.Model;

/// <summary>One line of the Database Admin history: a query that was run, or records that were deleted.</summary>
public class AdminAuditModel
{
    #region Properties

    public long flngId { get; set; }

    /// <summary>QUERY or DELETE.</summary>
    public string? fstrAction { get; set; }
    public string? fstrWho { get; set; }

    /// <summary>When it happened, in UTC.</summary>
    public DateTime fdtmWhen { get; set; }

    /// <summary>Number of records deleted. Null for a query.</summary>
    public long? flngRecords { get; set; }

    /// <summary>The query text, or the names of the groups that were deleted.</summary>
    public string? fstrDetail { get; set; }
    public string? fstrReason { get; set; }

    public bool IsDelete => fstrAction == "DELETE";

    #endregion
}
