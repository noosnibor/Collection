namespace Collection.Library.Model;

/// <summary>How many records one table holds, edit history included.</summary>
public class TableCountModel
{
    #region Properties

    /// <summary>Name of the database the portal is connected to (the same on every row).</summary>
    public string? fstrDatabase { get; set; }
    public string? fstrTable { get; set; }
    public long flngRecords { get; set; }

    #endregion
}
