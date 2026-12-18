CREATE TABLE [dbo].[tblSnapshotSession]
(
	[flngKey] UNIQUEIDENTIFIER NOT NULL,
    [flngVer] INT NOT NULL,
    [fstrUsername] NVARCHAR(50) NOT NULL,
    [fstrFullName] NVARCHAR(100) NOT NULL,
    [fstrLocationKey] NVARCHAR(10) NOT NULL,
    [fstrRole] NVARCHAR(50) NOT NULL,
    [fstrEnvironment] NVARCHAR(30) NOT NULL,
    [fstrEntryUrl] NVARCHAR(500) NOT NULL,
    [flngViewportW] INT NOT NULL,
    [flngViewportH] INT NOT NULL,
    [fstrUserAgent] NVARCHAR(500) NOT NULL,
    [flngFirstEventMs] BIGINT NULL,
    [flngLastEventMs] BIGINT NULL,
    [fdtmStart] DATETIME2(0) NOT NULL,
    [fdtmLastActivity] DATETIME2(0) NOT NULL,
    [fstrWho] NVARCHAR(50) NOT NULL,
    [fdtmWhen] DATETIME2(0) NOT NULL,

    CONSTRAINT PK_tblSnapshotSession PRIMARY KEY (flngKey, flngVer),
    INDEX IX_tblSnapshotSession_User NONCLUSTERED (fstrUsername, fdtmStart DESC),
    INDEX IX_tblSnapshotSession_LastActivity NONCLUSTERED (fdtmLastActivity)
)
