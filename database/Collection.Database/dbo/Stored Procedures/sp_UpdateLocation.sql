CREATE PROCEDURE [dbo].[sp_UpdateLocation]
    @flngKey         UNIQUEIDENTIFIER, 
	@fstrLocation    NVARCHAR(50),
    @fstrDescription NVARCHAR(50),
    @fstrAddress     NVARCHAR(255) = NULL,
    @fblnActive      BIT           = 1,
    @fstrWho         NVARCHAR(50)
AS
BEGIN

    UPDATE dbo.tblLocation
    SET flngVer = flngVer + 1
    WHERE flngKey = @flngKey
      AND flngVer >= 1;

    -- Archive the current (version 0) record as the newest backup (version 1)
    INSERT INTO dbo.tblLocation
        (flngKey, flngVer, fstrLocation, fstrDescription,
         fstrAddress, fblnActive, fstrWho, fdtmWhen)
    SELECT l.flngKey, 1, l.fstrLocation, l.fstrDescription,
           l.fstrAddress, l.fblnActive, l.fstrWho, l.fdtmWhen
    FROM dbo.tblLocation l
    WHERE l.flngKey = @flngKey
      AND l.flngVer = 0;

    -- Overwrite the current (version 0) record with the new values
    UPDATE dbo.tblLocation
    SET fstrLocation    = @fstrLocation,
        fstrDescription = @fstrDescription,
        fstrAddress     = @fstrAddress,
        fblnActive      = @fblnActive,
        fstrWho         = @fstrWho,
        fdtmWhen        = SYSUTCDATETIME()
    WHERE flngKey = @flngKey
      AND flngVer = 0;

END
