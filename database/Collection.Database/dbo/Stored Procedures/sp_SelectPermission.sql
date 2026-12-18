CREATE PROCEDURE [dbo].[sp_SelectPermission]
	@flngPermissionKey  INT = NULL,
	@flngRoleKey        INT = NULL
AS
BEGIN
	SET NOCOUNT ON;

    SELECT flngPermissionKey,
           flngRoleKey
    FROM    tblPermission
    WHERE (@flngPermissionKey   IS NULL OR flngPermissionKey    = @flngPermissionKey)
    AND (@flngRoleKey           IS NULL OR flngRoleKey          = @flngRoleKey)
END
