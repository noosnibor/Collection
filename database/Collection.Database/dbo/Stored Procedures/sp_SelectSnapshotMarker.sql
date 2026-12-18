CREATE PROCEDURE [dbo].[sp_SelectSnapshotMarker]
    @flngSessionKey UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

    SELECT
        m.flngTimestampMs,
        m.fstrKind,
        m.fstrLabel,
        m.fstrUrl,
        CASE WHEN m.flngTimestampMs - ISNULL(s.flngFirstEventMs, m.flngTimestampMs) < 0
             THEN 0
             ELSE m.flngTimestampMs - ISNULL(s.flngFirstEventMs, m.flngTimestampMs) END AS flngOffsetMs
    FROM dbo.tblSnapshotMarker m
    INNER JOIN dbo.tblSnapshotSession s ON s.flngKey = m.flngSessionKey AND s.flngVer = 0
    WHERE m.flngSessionKey = @flngSessionKey
    ORDER BY m.flngTimestampMs
END
