CREATE PROCEDURE [dbo].[sp_AddCollectionType]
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

    -- Overlap check against current versions of the same currency/location.
    -- UPDLOCK + HOLDLOCK prevents two concurrent calls from both passing
    -- the check and inserting overlapping ranges.
    IF EXISTS (
        SELECT 1
        FROM dbo.tblCollectionType WITH (UPDLOCK, HOLDLOCK)
        WHERE fstrType = @fstrType
          AND fstrLocation = @fstrLocation
          AND flngVer      = 0
    )
    BEGIN
        ROLLBACK TRANSACTION;
        ;THROW 50001, 'A collection type already exist for this location', 1;
    END

    INSERT INTO dbo.tblCollectionType
        (flngKey, flngVer, fstrType, fstrLocation, fblnActive, fstrWho, fdtmWhen)
    VALUES
        (@flngKey, 0, @fstrType, @fstrLocation, @fblnActive, @fstrWho, @fdtmWhen);

    COMMIT TRANSACTION;
END

