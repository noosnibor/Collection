CREATE PROCEDURE [dbo].[sp_SelectUser]
    @flngKey            UNIQUEIDENTIFIER = NULL,
	@fstrUsername       VARCHAR(50)     = NULL,
	@fstrLocationKey    VARCHAR(50)     = NULL,
    @fblnActive         BIT             = NULL
AS
BEGIN
	SET NOCOUNT ON;

    SELECT *
    FROM tblUser
    WHERE   (@flngKey      IS NULL OR flngKey         = @flngKey)
    AND     (@fstrUsername      IS NULL OR fstrUsername         = @fstrUsername)
    AND     (@fstrLocationKey   IS NULL OR fstrLocationKey      = @fstrLocationKey)
    AND     flngVer = 0
    AND     (@fblnActive        IS NULL OR fblnActive           = @fblnActive)
END
