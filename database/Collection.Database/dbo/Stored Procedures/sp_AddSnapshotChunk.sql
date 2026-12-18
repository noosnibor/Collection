CREATE PROCEDURE [dbo].[sp_AddSnapshotChunk]
    @flngKey         UNIQUEIDENTIFIER,
    @flngSessionKey  UNIQUEIDENTIFIER,
    @flngSequence    INT,
    @flngEventCount  INT,
    @flngFirstEventMs BIGINT,
    @flngLastEventMs  BIGINT,
    @fbytData        VARBINARY(MAX),
    @marker          dbo.tblBulkSnapshotMarker READONLY,
    @fstrWho         NVARCHAR(50)
AS
BEGIN
    SET XACT_ABORT ON;

    -- Only the person who owns the recording may add to it.
    IF NOT EXISTS (SELECT 1 FROM dbo.tblSnapshotSession
                   WHERE flngKey = @flngSessionKey AND flngVer = 0 AND fstrUsername = @fstrWho)
        RETURN;

    -- A chunk that was already saved (the browser retried) is accepted again without storing a copy.
    IF NOT EXISTS (SELECT 1 FROM dbo.tblSnapshotChunk
                   WHERE flngSessionKey = @flngSessionKey AND flngSequence = @flngSequence)
    BEGIN
        INSERT INTO dbo.tblSnapshotChunk
            (flngKey, flngVer, flngSessionKey, flngSequence, flngEventCount,
             flngFirstEventMs, flngLastEventMs, fbytData, fstrWho, fdtmWhen)
        VALUES
            (@flngKey, 0, @flngSessionKey, @flngSequence, @flngEventCount,
             @flngFirstEventMs, @flngLastEventMs, @fbytData, @fstrWho, SYSUTCDATETIME());

        INSERT INTO dbo.tblSnapshotMarker
            (flngKey, flngVer, flngSessionKey, flngTimestampMs, fstrKind, fstrLabel, fstrUrl, fstrWho, fdtmWhen)
        SELECT  NEWID(), 0, @flngSessionKey, flngTimestampMs, fstrKind, fstrLabel, fstrUrl, @fstrWho, SYSUTCDATETIME()
        FROM @marker;
    END

    -- Keeps the visit's start / end times and "last seen" up to date (also the row count the caller checks).
    UPDATE dbo.tblSnapshotSession
    SET flngFirstEventMs = CASE WHEN flngFirstEventMs IS NULL OR @flngFirstEventMs < flngFirstEventMs
                                THEN @flngFirstEventMs ELSE flngFirstEventMs END,
        flngLastEventMs  = CASE WHEN flngLastEventMs IS NULL OR @flngLastEventMs > flngLastEventMs
                                THEN @flngLastEventMs ELSE flngLastEventMs END,
        fdtmLastActivity = SYSUTCDATETIME()
    WHERE flngKey = @flngSessionKey AND flngVer = 0;
END
