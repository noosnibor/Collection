CREATE TABLE [dbo].[tblMemberType]
(
    [flngKey] UNIQUEIDENTIFIER NOT NULL, 
    [flngVer] INT NOT NULL, 
    [fstrType] NVARCHAR(50) NOT NULL, 
    [fstrLocation] NVARCHAR(50) NULL, 
    [fblnActive] BIT NULL, 
    [fstrWho] NVARCHAR(50) NULL, 
    [fdtmWhen] DATETIME2(0) NULL,

    CONSTRAINT PK_tblMemberType PRIMARY KEY (flngKey, flngVer),
)

GO
CREATE NONCLUSTERED INDEX IX_tblMemberType
    ON dbo.tblMemberType (fstrType, fstrLocation)
    INCLUDE (fblnActive, flngKey)
    WHERE flngVer = 0;
GO
