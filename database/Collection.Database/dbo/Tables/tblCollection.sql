CREATE TABLE [dbo].[tblCollection]
(
	flngKey                UNIQUEIDENTIFIER NOT NULL,
    flngVer                INT NOT NULL,
    fstrFirstname          VARCHAR(50) NOT NULL,
    fstrLastname           VARCHAR(50) NOT NULL,
    fstrEmailAddress       VARCHAR(50) NULL,
    fdtmTransactionDate    DATETIME2(0) NOT NULL,
    flngCollectionNumber   INT NOT NULL,
    flngMemberTypeKey      UNIQUEIDENTIFIER NOT NULL,
    flngCollectionTypeKey  UNIQUEIDENTIFIER NOT NULL,
    flngPaymentTypeKey     UNIQUEIDENTIFIER NOT NULL,
    fcurAmount             DECIMAL(18,2) NOT NULL,
    fcurLocalAmount        DECIMAL(18,2) NOT NULL,
    fstrCurrencyKey        VARCHAR(50) NOT NULL,
    fblnActive             BIT NOT NULL,
    fstrLocationKey        VARCHAR(50) NOT NULL,
    fstrWho                VARCHAR(50) NOT NULL,
    fdtmWhen               DATETIME2(0) NOT NULL,
    CONSTRAINT PK_tblCollection PRIMARY KEY CLUSTERED (flngKey, flngVer, fstrLocationKey)
)
