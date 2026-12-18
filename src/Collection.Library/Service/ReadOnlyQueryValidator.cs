using System.Text.RegularExpressions;

namespace Collection.Library.Service;

/// <summary>
/// Friendly first check of a query typed on the Database Admin page: one SELECT, nothing that changes data.
/// </summary>
/// <remarks>
/// This exists to give a clear message straight away. It is NOT the security boundary: the query also runs as a
/// database user that can only read (see <c>DatabaseAdminAccess</c>), which is what actually prevents changes.
/// </remarks>
public static partial class ReadOnlyQueryValidator
{
    #region Constants

    /// <summary>Longest query accepted. It is also the size of the column the query is recorded in.</summary>
    public const int MaxLength = 4000;

    #endregion

    #region Public Methods

    /// <summary>Returns <c>null</c> when the query may run, otherwise the reason it may not.</summary>
    public static string? Validate(string? sql)
    {
        if (string.IsNullOrWhiteSpace(sql))
            return "Type a query first, or pick a table.";

        if (sql.Length > MaxLength)
            return $"The query is too long. The limit is {MaxLength:N0} characters.";

        // Text in quotes, [names] and comments cannot do anything, so a word like 'delete' inside them is fine.
        var code = IgnoredText().Replace(sql, m => m.Value[0] is '-' or '/' ? " " : " x ").Trim().TrimEnd(';').TrimEnd();

        if (!StartsWithSelect().IsMatch(code))
            return "Only SELECT is allowed here. To remove records, use the Delete records tab.";

        if (code.Contains(';'))
            return "Run one query at a time.";

        var blocked = BlockedWord().Match(code);
        if (blocked.Success)
            return $"{blocked.Value.ToUpperInvariant()} is not allowed here, only SELECT. To remove records, use the Delete records tab.";

        return null;
    }

    #endregion

    #region Patterns

    [GeneratedRegex(@"'(?:[^']|'')*'|""(?:[^""]|"""")*""|\[(?:[^\]]|\]\])*\]|--[^\r\n]*|/\*.*?\*/", RegexOptions.Singleline)]
    private static partial Regex IgnoredText();

    [GeneratedRegex(@"^(select|with)\b", RegexOptions.IgnoreCase)]
    private static partial Regex StartsWithSelect();

    [GeneratedRegex(@"\b(insert|update|delete|merge|truncate|drop|alter|create|into|exec|execute|grant|revoke|deny|revert|"
                  + @"declare|set|use|backup|restore|shutdown|kill|waitfor|dbcc|bulk|openrowset|openquery|opendatasource)\b",
                    RegexOptions.IgnoreCase)]
    private static partial Regex BlockedWord();

    #endregion
}
