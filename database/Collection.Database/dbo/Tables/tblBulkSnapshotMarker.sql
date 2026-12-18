CREATE TYPE [dbo].[tblBulkSnapshotMarker] AS TABLE
(
	flngTimestampMs		BIGINT,
	fstrKind			NVARCHAR(20),
	fstrLabel			NVARCHAR(200),
	fstrUrl				NVARCHAR(500)
)
