CREATE PROCEDURE [dbo].[sp_AddCollection]
	@flngKey                UNIQUEIDENTIFIER,
	@fstrFirstname          VARCHAR(50),
	@fstrLastname           VARCHAR(50),
	@fstrEmailAddress       VARCHAR(50),
    @fdtmTransactionDate    DATETIME2(0),
	@flngCollectionNumber   INT,
	@flngMemberTypeKey      UNIQUEIDENTIFIER,
	@flngCollectionTypeKey  UNIQUEIDENTIFIER,
	@flngPaymentTypeKey     UNIQUEIDENTIFIER,
	@fcurAmount             DECIMAL(18,2),
	@fcurLocalAmount        DECIMAL(18,2),
	@fstrCurrencyKey        VARCHAR(50),
	@fstrLocationKey        VARCHAR(50),  
    @fblnActive             BIT,
    @fstrWho                VARCHAR(50),  
	@fdtmWhen               DATETIME2(0)
AS
BEGIN
SET XACT_ABORT ON;

    -- Financial period lock: nothing may be added to a closed month, quarter or year.
    IF dbo.fn_IsPeriodClosed(@fstrLocationKey, @fdtmTransactionDate) = 1
        THROW 51010, 'This date falls in a closed financial period. An administrator must reopen the period before a transaction can be added.', 1;

    BEGIN TRANSACTION;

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
    VALUES
    (   @flngKey,
        0,
        @fstrFirstname,
        @fstrLastname,
        @fstrEmailAddress,
        @fdtmTransactionDate,
        @flngCollectionNumber,
        @flngMemberTypeKey,
        @flngCollectionTypeKey,
        @flngPaymentTypeKey,
        @fcurAmount,
        @fcurLocalAmount,
        @fstrCurrencyKey,
        @fblnActive,
        @fstrLocationKey,
        @fstrWho, 
        @fdtmWhen
        );      

    COMMIT TRANSACTION;
END
