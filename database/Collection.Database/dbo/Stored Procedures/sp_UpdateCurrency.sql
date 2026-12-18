CREATE PROCEDURE [dbo].[sp_UpdateCurrency]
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
    IF @fdtmEffectiveFrom > @fdtmEffectiveTo
    BEGIN
        ;THROW 50000, 'Effective Start date must be on or before the Effective End date.', 1;
    END

    -- Financial period lock: history inside a closed period must not change, because it would
    -- change the local amounts those rates produced. Ending a rate later is still allowed.
    DECLARE @oFrom DATETIME2(0), @oTo DATETIME2(0), @oAmt DECIMAL(18,2), @oCur NVARCHAR(50),
            @oLoc NVARCHAR(50), @oType NVARCHAR(50), @oActive BIT;
    SELECT @oFrom = fdtmEffectiveFrom, @oTo = fdtmEffectiveTo, @oAmt = fcurAmount, @oCur = fstrCurrency,
           @oLoc = fstrLocation, @oType = fstrCurrencyType, @oActive = fblnActive
    FROM dbo.tblCurrency WHERE flngKey = @flngKey AND flngVer = 0;

    IF @oFrom IS NOT NULL AND
       (
           -- start date moved into / out of a closed period
           (@fdtmEffectiveFrom <> @oFrom
              AND (dbo.fn_IsPeriodClosed(@fstrLocation, @fdtmEffectiveFrom) = 1 OR dbo.fn_IsPeriodClosed(@oLoc, @oFrom) = 1))
           -- end date moved into / out of a closed period
        OR (@fdtmEffectiveTo <> @oTo
              AND (dbo.fn_IsPeriodClosed(@fstrLocation, @fdtmEffectiveTo) = 1 OR dbo.fn_IsPeriodClosed(@oLoc, @oTo) = 1))
           -- the rate itself changed while it started in a closed period
        OR (dbo.fn_IsPeriodClosed(@oLoc, @oFrom) = 1
              AND (@fcurAmount <> @oAmt OR @fstrCurrency <> @oCur OR @fstrLocation <> @oLoc
                   OR ISNULL(@fstrCurrencyType, '') <> ISNULL(@oType, '')
                   OR ISNULL(@fblnActive, 0) <> ISNULL(@oActive, 0)))
       )
        THROW 51013, 'This rate is in a closed financial period. An administrator must reopen the period before it can be changed.', 1;

    BEGIN TRANSACTION;

    -- Overlap check: ignore the record being updated (flngKey <> @flngKey),
    -- only compare against other CURRENT records of the same currency/location.
    IF EXISTS (
        SELECT 1
        FROM dbo.tblCurrency WITH (UPDLOCK, HOLDLOCK)
        WHERE fstrCurrency = @fstrCurrency
          AND fstrLocation = @fstrLocation
          AND flngVer      = 0
          AND flngKey     <> @flngKey
          AND @fdtmEffectiveFrom <= fdtmEffectiveTo
          AND @fdtmEffectiveTo   >= fdtmEffectiveFrom
    )
    BEGIN
        ROLLBACK TRANSACTION;
        ;THROW 50001, 'The effective date range overlaps an existing record for this currency and location.', 1;
    END

    DECLARE @flngMaxVer INT;
    SET @flngMaxVer = (SELECT ISNULL(MAX(flngVer), 0)
                       FROM dbo.tblCurrency
                       WHERE flngKey = @flngKey) + 1;

    -- Backup the current version record
    INSERT INTO dbo.tblCurrency
        (flngKey, flngVer, fstrCurrency, fstrLocation, fstrCurrencyType,
         fcurAmount, fblnActive, fstrWho, fdtmEffectiveFrom,
         fdtmEffectiveTo, fdtmWhen)
    SELECT c.flngKey, @flngMaxVer, c.fstrCurrency, c.fstrLocation, c.fstrCurrencyType,
           c.fcurAmount, c.fblnActive, c.fstrWho, c.fdtmEffectiveFrom,
           c.fdtmEffectiveTo, c.fdtmWhen
    FROM dbo.tblCurrency c
    WHERE c.flngKey = @flngKey
      AND c.flngVer = 0;

    -- Update the current version
    UPDATE dbo.tblCurrency
    SET fstrCurrency      = @fstrCurrency,
        fstrLocation      = @fstrLocation,
        fstrCurrencyType  = @fstrCurrencyType,
        fcurAmount        = @fcurAmount,
        fblnActive        = @fblnActive,
        fstrWho           = @fstrWho,
        fdtmEffectiveFrom = @fdtmEffectiveFrom,
        fdtmEffectiveTo   = @fdtmEffectiveTo,
        fdtmWhen          = GETDATE()
    WHERE flngKey = @flngKey
      AND flngVer = 0;

    COMMIT TRANSACTION;
END