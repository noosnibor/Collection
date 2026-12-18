CREATE PROCEDURE [dbo].[sp_SelectLocation]
    @flngKey        UNIQUEIDENTIFIER = NULL,
    @fstrLocation   NVARCHAR(50)     = NULL,
    @fblnActive     BIT              = NULL
AS
BEGIN
	SET NOCOUNT ON;

    SELECT
        flngKey,
        fstrLocation,
        fstrDescription,
        fstrAddress,
        fblnActive,
        fstrWho,
        fdtmWhen
    FROM dbo.tblLocation
    WHERE   (@flngKey IS NULL OR flngKey  = @flngKey)
    AND (@fstrLocation IS NULL OR fstrLocation  = @fstrLocation)
    AND (@fblnActive IS NULL OR fblnActive = @fblnActive)
    AND flngVer = 0
END
