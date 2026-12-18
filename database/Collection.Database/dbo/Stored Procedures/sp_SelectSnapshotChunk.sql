CREATE PROCEDURE [dbo].[sp_SelectSnapshotChunk]
    @flngSessionKey UNIQUEIDENTIFIER
AS
BEGIN
	SET NOCOUNT ON;

    SELECT
        flngKey,
        flngSessionKey,
        flngSequence,
        flngEventCount,
        flngFirstEventMs,
        flngLastEventMs,
        fbytData
    FROM dbo.tblSnapshotChunk
    WHERE flngSessionKey = @flngSessionKey
    AND flngVer = 0
    ORDER BY flngSequence
END
