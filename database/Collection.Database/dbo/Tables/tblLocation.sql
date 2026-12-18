CREATE TABLE [dbo].[tblLocation]
(
	[flngKey] UNIQUEIDENTIFIER NOT NULL, 
    [flngVer] INT NOT NULL, 
    [fstrLocation] NVARCHAR(50) NOT NULL, 
    [fstrDescription] NVARCHAR(50) NOT NULL, 
    [fstrAddress] NVARCHAR(255) NULL, 
    [fblnActive] BIT NULL, 
    [fstrWho] NVARCHAR(50) NULL, 
    [fdtmWhen] DATETIME2(0) NULL,

    CONSTRAINT PK_tblLocation PRIMARY KEY (flngKey, fstrLocation, flngVer)
)
