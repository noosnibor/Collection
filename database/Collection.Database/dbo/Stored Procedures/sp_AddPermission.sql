CREATE PROCEDURE [dbo].[sp_AddPermission]
	@permission dbo.tblBulkPermission READONLY
AS
BEGIN
    INSERT INTO tblPermission
        (
            flngPermissionKey,
            flngRoleKey
        )

        SELECT  flngPermissionKey, 
                flngRoleKey
        FROM @permission;
END
