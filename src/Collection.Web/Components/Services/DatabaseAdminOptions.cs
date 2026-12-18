namespace Collection.Web.Components.Services;

/// <summary>Settings for the Database Admin page.</summary>
/// <remarks>
/// Deleting is OFF unless a site turns it on. In Azure, add an App Service "Application setting":
/// <code>
/// DatabaseAdmin__AllowDelete = true
/// </code>
/// Remove it (or set it to false) as soon as the clean-up is done. Queries work either way.
/// </remarks>
public class DatabaseAdminOptions
{
    /// <summary>The section name in configuration.</summary>
    public const string SectionName = "DatabaseAdmin";

    /// <summary>Records can only be deleted when this is true.</summary>
    public bool AllowDelete { get; set; }
}
