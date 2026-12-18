CREATE PROCEDURE [dbo].[sp_AddCurrency]
    @flngKey           UNIQUEIDENTIFIER,
    @fstrCurrency      NVARCHAR(50),
    @fstrLocation      NVARCHAR(50),
    @fstrCurrencyType  NVARCHAR(50),
    @fcurAmount        DECIMAL(18,2),
    @fblnActive        BIT,
    @fstrWho           NVARCHAR(50),
    @fdtmEffectiveFrom DATETIME2(0),
    @fdtmEffectiveTo   DATETIME2(0)
AS
BEGIN
SET XACT_ABORT ON;
    -- Basic sanity check on the range itself
    IF @fdtmEffectiveFrom > @fdtmEffectiveTo
    BEGIN
        ;THROW 50000, 'Effective Start date must be on or before the Effective End date.', 1;
    END

    -- Financial period lock: a rate cannot start inside a closed month, quarter or year.
    IF dbo.fn_IsPeriodClosed(@fstrLocation, @fdtmEffectiveFrom) = 1
        THROW 51012, 'The effective start date falls in a closed financial period. An administrator must reopen the period before a rate can be added.', 1;

    BEGIN TRANSACTION;

    -- Overlap check against current versions of the same currency/location.
    -- UPDLOCK + HOLDLOCK prevents two concurrent calls from both passing
    -- the check and inserting overlapping ranges.
    IF EXISTS (
        SELECT 1
        FROM dbo.tblCurrency WITH (UPDLOCK, HOLDLOCK)
        WHERE fstrCurrency = @fstrCurrency
          AND fstrLocation = @fstrLocation
          AND flngVer      = 0
          AND @fdtmEffectiveFrom <= fdtmEffectiveTo
          AND @fdtmEffectiveTo   >= fdtmEffectiveFrom
    )
    BEGIN
        ROLLBACK TRANSACTION;
        ;THROW 50001, 'The effective date range overlaps an existing record for this currency and location.', 1;
    END

    INSERT INTO dbo.tblCurrency
        (flngKey, flngVer, fstrCurrency, fstrLocation, fstrCurrencyType,
         fcurAmount, fblnActive, fstrWho, fdtmEffectiveFrom,
         fdtmEffectiveTo, fdtmWhen)
    VALUES
        (@flngKey, 0, @fstrCurrency, @fstrLocation, @fstrCurrencyType,
         @fcurAmount, @fblnActive, @fstrWho, @fdtmEffectiveFrom,
         @fdtmEffectiveTo, GETDATE());

    COMMIT TRANSACTION;
END