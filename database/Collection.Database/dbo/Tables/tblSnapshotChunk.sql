CREATE TABLE [dbo].[tblSnapshotChunk]
(
	[flngKey] UNIQUEIDENTIFIER NOT NULL,
    [flngVer] INT NOT NULL,
    [flngSessionKey] UNIQUEIDENTIFIER NOT NULL,
    [flngSequence] INT NOT NULL,
    [flngEventCount] INT NOT NULL,
    [flngFirstEventMs] BIGINT NOT NULL,
    [flngLastEventMs] BIGINT NOT NULL,
    [fbytData] VARBINARY(MAX) NOT NULL,
    [fstrWho] NVARCHAR(50) NOT NULL,
    [fdtmWhen] DATETIME2(0) NOT NULL,

    CONSTRAINT PK_tblSnapshotChunk PRIMARY KEY (flngKey, flngVer),
    INDEX UX_tblSnapshotChunk_Session UNIQUE NONCLUSTERED (flngSessionKey, flngSequence)
)
