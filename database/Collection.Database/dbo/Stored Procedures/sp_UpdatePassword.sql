CREATE PROCEDURE [dbo].[sp_UpdatePassword]
	@fstrUsername NVARCHAR(50),
    @fstrPassword NVARCHAR(255),
    @fblnPasswordChanged BIT
AS
BEGIN	
SET XACT_ABORT ON;
    BEGIN TRANSACTION;
	UPDATE tblUser SET
	fstrPassword		= @fstrPassword,
	fblnPasswordChanged = 1
	WHERE fstrUsername	= @fstrUsername
	AND flngVer			= 0

	  COMMIT TRANSACTION;
END
