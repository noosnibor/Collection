CREATE PROCEDURE [dbo].[sp_SelectSnapshotSession]
    @fstrUsername NVARCHAR(50)
AS
BEGIN
	SET NOCOUNT ON;

    SELECT TOP (200)
        s.flngKey,
        s.fdtmStart,
        ISNULL(s.flngLastEventMs - s.flngFirstEventMs, 0)                    AS flngDurationMs,
        s.fstrEntryUrl,
        (SELECT COUNT(*) FROM dbo.tblSnapshotMarker m
          WHERE m.flngSessionKey = s.flngKey)                                AS flngMarkerCount,
        s.fstrEnvironment,
        s.flngViewportW,
        s.flngViewportH
    FROM dbo.tblSnapshotSession s
    WHERE s.fstrUsername = @fstrUsername
    AND s.flngVer = 0
    ORDER BY s.fdtmStart DESC
END
