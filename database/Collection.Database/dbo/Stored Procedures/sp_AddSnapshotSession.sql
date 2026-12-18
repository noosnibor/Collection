CREATE PROCEDURE [dbo].[sp_AddSnapshotSession]
    @flngKey         UNIQUEIDENTIFIER,
    @fstrUsername    NVARCHAR(50),
    @fstrFullName    NVARCHAR(100),
    @fstrLocationKey NVARCHAR(10),
    @fstrRole        NVARCHAR(50),
    @fstrEnvironment NVARCHAR(30),
    @fstrEntryUrl    NVARCHAR(500),
    @flngViewportW   INT,
    @flngViewportH   INT,
    @fstrUserAgent   NVARCHAR(500),
    @fstrWho         NVARCHAR(50)
AS
BEGIN
 SET XACT_ABORT ON;
    INSERT INTO dbo.tblSnapshotSession
        (flngKey, flngVer, fstrUsername, fstrFullName, fstrLocationKey, fstrRole,
         fstrEnvironment, fstrEntryUrl, flngViewportW, flngViewportH, fstrUserAgent,
         fdtmStart, fdtmLastActivity, fstrWho, fdtmWhen)
    VALUES
        (@flngKey, 0, @fstrUsername, @fstrFullName, @fstrLocationKey, @fstrRole,
         @fstrEnvironment, @fstrEntryUrl, @flngViewportW, @flngViewportH, @fstrUserAgent,
         SYSUTCDATETIME(), SYSUTCDATETIME(), @fstrWho, SYSUTCDATETIME());
END
