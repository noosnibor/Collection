CREATE PROCEDURE [dbo].[sp_UpdateCollection]
	@flngKey UNIQUEIDENTIFIER,
	@fstrFirstname VARCHAR(50),
	@fstrLastname VARCHAR(50),
	@fstrEmailAddress VARCHAR(50),
    @fdtmTransactionDate DATETIME2(0),
	@flngCollectionNumber INT,
	@flngMemberTypeKey UNIQUEIDENTIFIER,
	@flngCollectionTypeKey UNIQUEIDENTIFIER,
	@flngPaymentTypeKey UNIQUEIDENTIFIER,
	@fcurAmount DECIMAL(18,2),
	@fcurLocalAmount DECIMAL(18,2),
	@fstrCurrencyKey VARCHAR(50),
	@fstrLocationKey VARCHAR(50),
    @fblnActive BIT,
    @fstrWho VARCHAR(50),
	@fdtmWhen DATETIME2(0)
AS
BEGIN

SET XACT_ABORT ON;

    -- Financial period lock: the NEW date and the date the record has today must both be open.
    -- (The second check stops a record being moved or deactivated out of a closed period.)
    IF dbo.fn_IsPeriodClosed(@fstrLocationKey, @fdtmTransactionDate) = 1
       OR EXISTS (SELECT 1 FROM dbo.tblCollection c
                  WHERE c.flngKey = @flngKey AND c.flngVer = 0
                    AND dbo.fn_IsPeriodClosed(c.fstrLocationKey, c.fdtmTransactionDate) = 1)
        THROW 51011, 'This transaction is in a closed financial period. An administrator must reopen the period before it can be changed.', 1;


    BEGIN TRANSACTION;

    DECLARE @flngMaxVer INT;
    SET @flngMaxVer = (SELECT ISNULL(MAX(flngVer), 0)
                       FROM dbo.tblCollection
                       WHERE flngKey = @flngKey) + 1;

    -- Backup the current version record
    INSERT INTO dbo.tblCollection
    (   flngKey,
        flngver,
        fstrFirstname,
        fstrLastname,
        fstrEmailAddress,
        fdtmTransactionDate,
        flngCollectionNumber,
        flngMemberTypeKey,
        flngCollectionTypeKey,
        flngPaymentTypeKey,
        fcurAmount,
        fcurLocalAmount,
        fstrCurrencyKey,
        fblnActive,
        fstrLocationKey,
        fstrWho,
        fdtmWhen
    )
    SELECT flngKey,
        @flngMaxVer,
        fstrFirstname,
        fstrLastname,
        fstrEmailAddress,
        fdtmTransactionDate,
        flngCollectionNumber,
        flngMemberTypeKey,
        flngCollectionTypeKey,
        flngPaymentTypeKey,
        fcurAmount,
        fcurLocalAmount,
        fstrCurrencyKey,
        fblnActive,
        fstrLocationKey,
        fstrWho,
        fdtmWhen   
   FROM tblCollection WHERE flngKey = @flngKey 
   AND flngVer = 0

    -- Update the current version
    UPDATE dbo.tblCollection
                SET
                    fstrFirstname         = @fstrFirstname,
                    fstrLastname          = @fstrLastname,
                    fstrEmailAddress      = @fstrEmailAddress,
                    fdtmTransactionDate   = @fdtmTransactionDate,
                    flngCollectionNumber  = @flngCollectionNumber,
                    flngMemberTypeKey     = @flngMemberTypeKey,
                    flngCollectionTypeKey = @flngCollectionTypeKey,
                    flngPaymentTypeKey    = @flngPaymentTypeKey,
                    fcurAmount            = @fcurAmount,
                    fcurLocalAmount       = @fcurLocalAmount,
                    fstrCurrencyKey       = @fstrCurrencyKey,
                    fstrLocationKey       = @fstrLocationKey,
                    fblnActive            = @fblnActive,
                    fstrWho               = @fstrWho,
                    fdtmWhen              = @fdtmWhen
                WHERE flngKey             = @flngKey
                  AND flngVer             = 0

    COMMIT TRANSACTION;
END
