CREATE PROCEDURE [dbo].[sp_SelectUserInPermission]
	@fstrUsername		VARCHAR(50),
	@fstrLocationKey	VARCHAR(50)
AS
BEGIN
	SET NOCOUNT ON;

	 SELECT p.flngPermissionKey

	 FROM tblUser u

	 INNER JOIN tblPermission p
	 ON p.flngRoleKey		= u.flngRoleKey

	 WHERE u.fstrUsername	= @fstrUsername
	 AND u.fstrLocationKey	= @fstrLocationKey
	 AND flngVer			= 0
END
