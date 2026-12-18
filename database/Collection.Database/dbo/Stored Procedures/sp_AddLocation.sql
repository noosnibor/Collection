CREATE PROCEDURE [dbo].[sp_AddLocation]
    @flngKey         UNIQUEIDENTIFIER,
    @fstrLocation    NVARCHAR(50),
    @fstrDescription NVARCHAR(50),
    @fstrAddress     NVARCHAR(255) = NULL,
    @fblnActive      BIT           = 1,
    @fstrWho         NVARCHAR(50)
AS
BEGIN
 SET XACT_ABORT ON;
    INSERT INTO dbo.tblLocation
        (flngKey, flngVer, fstrLocation, fstrDescription,
         fstrAddress, fblnActive, fstrWho, fdtmWhen)
    VALUES
        (@flngKey, 0, @fstrLocation, @fstrDescription,
         @fstrAddress, @fblnActive, @fstrWho, SYSUTCDATETIME());
END
