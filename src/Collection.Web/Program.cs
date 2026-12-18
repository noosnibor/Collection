using Collection.Data;
using Collection.Library.Repository;
using Collection.Library.Service;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Components.Authorization;
using Collection.Web.Components;
using Collection.Web.Components.Custom.Toast;
using Collection.Web.Components.Services;

// Helper for setting up the System Admin:  dotnet Collection.Web.dll --hash-password "your password"
// Prints the BCrypt hash to put in the SystemAdmin__PasswordHash setting, then exits (the web app is not started).
if (args.Length == 2 && args[0] == "--hash-password")
{
    Console.WriteLine(BCrypt.Net.BCrypt.HashPassword(args[1]));
    return;
}

var builder = WebApplication.CreateBuilder(args);

// Built-in System Admin (configured on the server, not stored in the database).
builder.Services.Configure<SystemAdminOptions>(builder.Configuration.GetSection(SystemAdminOptions.SectionName));

// Database Admin page: deleting stays off unless the site turns it on (DatabaseAdmin__AllowDelete).
builder.Services.Configure<DatabaseAdminOptions>(builder.Configuration.GetSection(DatabaseAdminOptions.SectionName));

#region Blazor

builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents()
    // Snapshot sends each few seconds of recording from the browser to the server in one message.
    // SignalR's default limit is 32 KB; a bigger message silently drops the connection, so nothing was ever saved.
    .AddHubOptions(options => options.MaximumReceiveMessageSize = 4 * 1024 * 1024);

#endregion

#region Data access and repositories

builder.Services.AddScoped<IDataAccess, DataAccess>();
builder.Services.AddScoped<ILocationRepository, LocationRepository>();
builder.Services.AddScoped<ICurrencyRepository, CurrencyRepository>();
builder.Services.AddScoped<ICollectionTypeRepository, CollectionTypeRepository>();
builder.Services.AddScoped<IPaymentTypeRepository, PaymentTypeRepository>();
builder.Services.AddScoped<IMemberTypeRepository, MemberTypeRepository>();
builder.Services.AddScoped<ICollectionRepository, CollectionRepository>();
builder.Services.AddScoped<IUserRepository, UserRepository>();
builder.Services.AddScoped<IReportRepository, ReportRepository>();
builder.Services.AddScoped<IPeriodRepository, PeriodRepository>();
builder.Services.AddScoped<ISnapshotRepository, SnapshotRepository>();
builder.Services.AddScoped<IPermissionRepository, PermissionRepository>();
builder.Services.AddScoped<IDatabaseAdminAccess, DatabaseAdminAccess>();
builder.Services.AddScoped<IDatabaseAdminRepository, DatabaseAdminRepository>();

#endregion

#region Authentication and authorization

builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<AuthenticationStateProvider, CustomAuthenticationService>();
builder.Services.AddScoped<IAuthorizationHandler, PermissionAuthorizarionHandlerService>();

// One policy per permission name; each policy requires that permission claim.
builder.Services.AddAuthorizationCore(options =>
{
    var permissions = StaticDataService
        .GetPermissions()
        .Select(x => x.Name)
        .Where(name => !string.IsNullOrWhiteSpace(name))
        .Distinct();

    foreach (var permission in permissions)
    {
        options.AddPolicy(permission!, policy =>
            policy.Requirements.Add(new PermissionRequirementService(permission!)));
    }

    // System Admins only. Not a permission, so it can never be granted to another role in the User module.
    options.AddPolicy(PortalPolicies.SystemAdminOnly, policy => policy.RequireAssertion(context =>
        context.User.Identity?.IsAuthenticated == true
        && (context.User.HasClaim(PortalClaims.SystemAdmin, "true") || context.User.HasClaim(PortalClaims.Role, "System Admin"))));
});

#endregion

#region Application services

builder.Services.AddScoped(typeof(ILogService<>), typeof(LogService<>));
builder.Services.AddScoped<ToastService>();
builder.Services.AddScoped<UserSessionService>();
builder.Services.AddScoped<AppVersionService>();
builder.Services.AddScoped<ChangePasswordMoveableObject>();
builder.Services.AddScoped<ThemeService>();
builder.Services.AddScoped<LocalTimeService>();  // shows stored UTC times in the viewer's own time zone
builder.Services.AddScoped<ReportExportService>();
builder.Services.AddScoped<IDatabaseAdminService, DatabaseAdminService>();  // System Admin only: queries and deleting records

// Snapshot: removes old recordings once a day (does nothing while Snapshot:Enabled is false).
builder.Services.AddHostedService<SnapshotRetentionService>();

// QuestPDF licence – must be set once at startup (Community licence).
QuestPDF.Settings.License = QuestPDF.Infrastructure.LicenseType.Community;

#endregion

var app = builder.Build();

#region HTTP pipeline

if (!app.Environment.IsDevelopment())
{
    // Unhandled errors render /Error (Components/Pages/Error.razor).
    app.UseExceptionHandler("/Error", createScopeForErrors: true);

    // Default HSTS is 30 days; revisit for production (https://aka.ms/aspnetcore-hsts).
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseAntiforgery();

app.MapStaticAssets();

// BUG FIX: refreshing a page, or opening its address directly, gave a server error. The web server saw the page's
// [Authorize] and tried to check the sign-in itself, but the sign-in lives in the Blazor connection, not in a cookie.
// The check is NOT removed: the server only sends an empty shell here (prerendering is off in App.razor), and
// AuthorizeRouteView in Routes.razor still refuses the page or sends the person back to the home page.
app.MapRazorComponents<App>()
    .AddInteractiveServerRenderMode()
    .AllowAnonymous();

#endregion

app.Run();
