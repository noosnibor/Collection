-- Run once per environment AFTER the period tables and procedures are published.
-- Gives the period permissions (see StaticDataService) to Administrator (1) and System Admin (6):
--   91 Period.View    - open the Financial Periods page
--   92 Period.Close   - close a month, quarter or year
--   93 Period.Reopen  - reopen a closed period (a reason is required)
-- The stored procedures ALSO check that the user is an administrator, so granting 92/93 to another role
-- will show the buttons but the database will still refuse.
INSERT INTO dbo.tblPermission (flngPermissionKey, flngRoleKey)
SELECT v.p, v.r
FROM (VALUES (91, 1), (92, 1), (93, 1), (91, 6), (92, 6), (93, 6)) AS v(p, r)
WHERE NOT EXISTS (SELECT 1 FROM dbo.tblPermission x WHERE x.flngPermissionKey = v.p AND x.flngRoleKey = v.r);
GO
