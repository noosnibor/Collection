-- Run once per environment AFTER the Database Admin table and procedures are published.
-- Safe to run again.
--
-- Queries typed on the Database Admin page run as the user created here, never as the application itself.
-- It has no login and no password, and it can only read. So even if a query got past the checks in the
-- application, the database itself would refuse to change anything.
--
-- There is no row to add to tblPermission: the page is for System Admins only and cannot be granted to another role.

IF DATABASE_PRINCIPAL_ID(N'PortalQueryReader') IS NULL
    CREATE USER [PortalQueryReader] WITHOUT LOGIN;
GO

GRANT SELECT ON SCHEMA::dbo TO [PortalQueryReader];
GO

-- Passwords can never be read, sorted or searched from the page (temporary passwords are stored as typed).
DENY SELECT ON OBJECT::dbo.tblUser ([fstrPassword]) TO [PortalQueryReader];
GO

-- Only needed when the application signs in to the database as a user that is NOT the owner (db_owner / server admin).
-- Replace the name and remove the dashes:
-- GRANT IMPERSONATE ON USER::[PortalQueryReader] TO [your_application_user];
-- GO
