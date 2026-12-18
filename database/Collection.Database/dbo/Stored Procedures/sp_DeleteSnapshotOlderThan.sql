CREATE PROCEDURE [dbo].[sp_DeleteSnapshotOlderThan]
    @fdtmBefore DATETIME2(0)
AS
BEGIN
 SET XACT_ABORT ON;

    DECLARE @old TABLE (flngKey UNIQUEIDENTIFIER PRIMARY KEY);

    INSERT INTO @old (flngKey)
    SELECT flngKey FROM dbo.tblSnapshotSession WHERE fdtmLastActivity < @fdtmBefore;

    DELETE FROM dbo.tblSnapshotChunk  WHERE flngSessionKey IN (SELECT flngKey FROM @old);
    DELETE FROM dbo.tblSnapshotMarker WHERE flngSessionKey IN (SELECT flngKey FROM @old);
    DELETE FROM dbo.tblSnapshotSession WHERE flngKey IN (SELECT flngKey FROM @old);
END
