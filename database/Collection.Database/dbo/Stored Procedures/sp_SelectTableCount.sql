CREATE PROCEDURE [dbo].[sp_SelectTableCount]
AS
BEGIN
    SET NOCOUNT ON;

    -- How many records each table holds (edit history included), plus the name of the database we are connected to.
    -- tblAdminAudit is left out on purpose: it can never be cleared.
    SELECT fstrDatabase = t.d, fstrTable = t.n, flngRecords = t.c
    FROM (
    SELECT DB_NAME(), 'tblCollection', COUNT_BIG(*) FROM dbo.tblCollection
    UNION ALL SELECT DB_NAME(), 'tblPeriod', COUNT_BIG(*) FROM dbo.tblPeriod
    UNION ALL SELECT DB_NAME(), 'tblPeriodAudit', COUNT_BIG(*) FROM dbo.tblPeriodAudit
    UNION ALL SELECT DB_NAME(), 'tblCollectionType', COUNT_BIG(*) FROM dbo.tblCollectionType
    UNION ALL SELECT DB_NAME(), 'tblMemberType', COUNT_BIG(*) FROM dbo.tblMemberType
    UNION ALL SELECT DB_NAME(), 'tblPaymentType', COUNT_BIG(*) FROM dbo.tblPaymentType
    UNION ALL SELECT DB_NAME(), 'tblCurrency', COUNT_BIG(*) FROM dbo.tblCurrency
    UNION ALL SELECT DB_NAME(), 'tblLocation', COUNT_BIG(*) FROM dbo.tblLocation
    UNION ALL SELECT DB_NAME(), 'tblUser', COUNT_BIG(*) FROM dbo.tblUser
    UNION ALL SELECT DB_NAME(), 'tblPermission', COUNT_BIG(*) FROM dbo.tblPermission
    UNION ALL SELECT DB_NAME(), 'tblSnapshotSession', COUNT_BIG(*) FROM dbo.tblSnapshotSession
    UNION ALL SELECT DB_NAME(), 'tblSnapshotMarker', COUNT_BIG(*) FROM dbo.tblSnapshotMarker
    UNION ALL SELECT DB_NAME(), 'tblSnapshotChunk', COUNT_BIG(*) FROM dbo.tblSnapshotChunk
    ) AS t(d, n, c);
END
GO
