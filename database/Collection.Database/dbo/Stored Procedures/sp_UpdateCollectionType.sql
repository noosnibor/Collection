CREATE PROCEDURE [dbo].[sp_UpdateCollectionType]
	@flngKey      UNIQUEIDENTIFIER,
	@fstrType     NVARCHAR(50),
    @fstrLocation NVARCHAR(50),
    @fblnActive   BIT, 
    @fstrWho      NVARCHAR(50),
    @fdtmWhen     DATETIME2(0)
AS
BEGIN
SET XACT_ABORT ON;
    BEGIN TRANSACTION;

    -- Overlap check: ignore the record being updated (flngKey <> @flngKey),
    -- only compare against other CURRENT records of the same currency/location.
    IF EXISTS (
        SELECT 1
        FROM dbo.tblCollectionType WITH (UPDLOCK, HOLDLOCK)
        WHERE fstrType = @fstrType
          AND fstrLocation = @fstrLocation
          AND flngVer      = 0
          AND flngKey <> @flngKey
    )
    BEGIN
        ROLLBACK TRANSACTION;
        ;THROW 50001, 'A collection type already exist for that location', 1;
    END

    DECLARE @flngMaxVer INT;
    SET @flngMaxVer = (SELECT ISNULL(MAX(flngVer), 0)
                       FROM dbo.tblCollectionType
                       WHERE flngKey = @flngKey) + 1;

    -- Backup the current version record
    INSERT INTO dbo.tblCollectionType
        (flngKey, flngVer, fstrType, fstrLocation, fblnActive, fstrWho, fdtmWhen)
    SELECT c.flngKey, @flngMaxVer, c.fstrType,  c.fstrLocation, c.fblnActive, c.fstrWho, c.fdtmWhen
    FROM dbo.tblCollectionType c
    WHERE c.flngKey = @flngKey
      AND c.flngVer = 0;

    -- Update the current version
    UPDATE dbo.tblCollectionType
    SET fstrType          = @fstrType,
        fstrLocation      = @fstrLocation,
        fblnActive        = @fblnActive,
        fstrWho           = @fstrWho,
        fdtmWhen          = @fdtmWhen
    WHERE flngKey = @flngKey
      AND flngVer = 0;

    COMMIT TRANSACTION;
END
