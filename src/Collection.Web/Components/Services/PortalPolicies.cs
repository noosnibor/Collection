namespace Collection.Web.Components.Services;

/// <summary>Authorization policies that are not permissions.</summary>
public static class PortalPolicies
{
    /// <summary>
    /// System Admins only. This is deliberately not a permission in <c>StaticDataService</c>: anyone who can open the
    /// User module can give a permission to any role, and nobody may be given this page that way.
    /// </summary>
    public const string SystemAdminOnly = "SystemAdminOnly";
}
