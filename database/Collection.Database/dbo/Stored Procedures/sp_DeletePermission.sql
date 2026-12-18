CREATE PROCEDURE [dbo].[sp_DeletePermission]
	@flngPermissionKey	INT,
	@flngRoleKey		INT
AS
BEGIN
	DELETE FROM 
	tblPermission 
	WHERE flngPermissionKey = @flngPermissionKey AND flngRoleKey = @flngRoleKey
END