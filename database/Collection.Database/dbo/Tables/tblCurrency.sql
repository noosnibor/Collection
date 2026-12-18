CREATE TABLE [dbo].[tblCurrency]
(
	[flngKey] UNIQUEIDENTIFIER NOT NULL, 
    [flngVer] INT NOT NULL,
    [fstrCurrency] NVARCHAR(50) NOT NULL, 
    [fstrLocation] NVARCHAR(50) NOT NULL, 
    [fstrCurrencyType] NVARCHAR(50) NULL, 
    [fcurAmount] DECIMAL(18, 2) NOT NULL, 
    [fblnActive] BIT NULL, 
    [fstrWho] NVARCHAR(50) NULL, 
    [fdtmEffectiveFrom] DATETIME2(0) NOT NULL, 
    [fdtmEffectiveTo] DATETIME2(0) NOT NULL, 
    [fdtmWhen] DATETIME2(0) NULL, 

    CONSTRAINT PK_tblCurrency PRIMARY KEY (flngKey, flngVer),

    CONSTRAINT CK_tblCurrency_DateRange CHECK (fdtmEffectiveFrom <= fdtmEffectiveTo)

)
GO
CREATE NONCLUSTERED INDEX IX_tblCurrency_Overlap
    ON dbo.tblCurrency (fstrCurrency, fstrLocation)
    INCLUDE (fdtmEffectiveFrom, fdtmEffectiveTo, flngKey)
    WHERE flngVer = 0;
GO
