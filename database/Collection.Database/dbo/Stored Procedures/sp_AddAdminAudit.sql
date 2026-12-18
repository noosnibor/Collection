CREATE PROCEDURE [dbo].[sp_AddAdminAudit]
    @fstrDetail      NVARCHAR(4000),   -- the query that is about to run
    @fstrWho         NVARCHAR(50),
    @fdtmWhen        DATETIME2(0),
    @fblnSystemAdmin BIT = 0           -- 1 = the built-in System Admin (configured on the server, not in tblUser)
AS
BEGIN
    SET NOCOUNT OFF;
    SET XACT_ABORT ON;

    -- Only an active System Admin (role 6) may run queries. The application calls this BEFORE every query,
    -- so someone whose role was removed while signed in is stopped here, and no query can run without a record of it.
    IF ISNULL(@fblnSystemAdmin, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.tblUser u
                   WHERE u.fstrUsername = @fstrWho AND u.flngVer = 0 AND u.fblnActive = 1
                     AND u.flngRoleKey = 6)
        THROW 51020, 'Only a System Admin can use the Database Admin page.', 1;

    INSERT INTO dbo.tblAdminAudit (fstrAction, fstrWho, fdtmWhen, flngRecords, fstrDetail, fstrReason)
    VALUES ('QUERY', @fstrWho, @fdtmWhen, NULL, @fstrDetail, NULL);
END
GO
