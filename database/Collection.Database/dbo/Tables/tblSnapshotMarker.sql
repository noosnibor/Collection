CREATE TABLE [dbo].[tblSnapshotMarker]
(
	[flngKey] UNIQUEIDENTIFIER NOT NULL,
    [flngVer] INT NOT NULL,
    [flngSessionKey] UNIQUEIDENTIFIER NOT NULL,
    [flngTimestampMs] BIGINT NOT NULL,
    [fstrKind] NVARCHAR(20) NOT NULL,
    [fstrLabel] NVARCHAR(200) NOT NULL,
    [fstrUrl] NVARCHAR(500) NULL,
    [fstrWho] NVARCHAR(50) NOT NULL,
    [fdtmWhen] DATETIME2(0) NOT NULL,

    CONSTRAINT PK_tblSnapshotMarker PRIMARY KEY (flngKey, flngVer),
    INDEX IX_tblSnapshotMarker_Session NONCLUSTERED (flngSessionKey, flngTimestampMs)
)
