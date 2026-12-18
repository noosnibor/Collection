CREATE PROCEDURE [dbo].[sp_SelectAdminAudit]
    @flngTop    INT         = 20,
    @fstrAction VARCHAR(10) = NULL     -- QUERY, DELETE, or NULL for both
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (@flngTop) flngId, fstrAction, fstrWho, fdtmWhen, flngRecords, fstrDetail, fstrReason
    FROM dbo.tblAdminAudit
    WHERE (@fstrAction IS NULL OR fstrAction = @fstrAction)
    ORDER BY flngId DESC;
END
GO
