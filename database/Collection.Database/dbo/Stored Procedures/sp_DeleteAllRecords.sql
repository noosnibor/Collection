CREATE PROCEDURE [dbo].[sp_DeleteAllRecords]
    @fblnCollections BIT,              -- tblCollection
    @fblnPeriods     BIT,              -- tblPeriod, tblPeriodAudit
    @fblnSnapshots   BIT,              -- tblSnapshotSession, tblSnapshotMarker, tblSnapshotChunk
    @fblnSetup       BIT,              -- tblCollectionType, tblMemberType, tblPaymentType, tblCurrency, tblLocation
    @fblnUsers       BIT,              -- tblUser, tblPermission
    @fstrDatabase    NVARCHAR(128),    -- the database name the person typed; must match this database
    @fstrReason      NVARCHAR(250),
    @fstrWho         NVARCHAR(50),
    @fdtmWhen        DATETIME2(0),
    @fblnSystemAdmin BIT = 0           -- 1 = the built-in System Admin (configured on the server, not in tblUser)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;                 -- any error undoes everything

    -- Only an active System Admin (role 6) may do this. An Administrator (role 1) may not.
    -- The check is repeated here so it holds even if the role was removed while the person was signed in.
    IF ISNULL(@fblnSystemAdmin, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.tblUser u
                   WHERE u.fstrUsername = @fstrWho AND u.flngVer = 0 AND u.fblnActive = 1
                     AND u.flngRoleKey = 6)
        THROW 51020, 'Only a System Admin can delete records.', 1;

    IF ISNULL(@fstrDatabase, N'') <> DB_NAME()
        THROW 51021, 'The database name does not match. Nothing was deleted.', 1;

    IF LEN(LTRIM(RTRIM(ISNULL(@fstrReason, N'')))) < 5
        THROW 51022, 'A reason of at least 5 characters is required. Nothing was deleted.', 1;

    DECLARE @total BIGINT = 0, @detail NVARCHAR(4000) = N'';

    BEGIN TRANSACTION;

    IF @fblnCollections = 1
    BEGIN
        DELETE FROM dbo.tblCollection;
        SET @total += ROWCOUNT_BIG();
        SET @detail += N', Collections';
    END

    IF @fblnPeriods = 1
    BEGIN
        DELETE FROM dbo.tblPeriodAudit;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblPeriod;
        SET @total += ROWCOUNT_BIG();
        SET @detail += N', Financial periods';
    END

    IF @fblnSnapshots = 1
    BEGIN
        DELETE FROM dbo.tblSnapshotChunk;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblSnapshotMarker;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblSnapshotSession;
        SET @total += ROWCOUNT_BIG();
        SET @detail += N', Snapshot recordings';
    END

    IF @fblnSetup = 1
    BEGIN
        DELETE FROM dbo.tblCollectionType;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblMemberType;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblPaymentType;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblCurrency;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblLocation;
        SET @total += ROWCOUNT_BIG();
        SET @detail += N', Setup lists';
    END

    IF @fblnUsers = 1
    BEGIN
        DELETE FROM dbo.tblPermission;
        SET @total += ROWCOUNT_BIG();
        DELETE FROM dbo.tblUser;
        SET @total += ROWCOUNT_BIG();
        SET @detail += N', Users and permissions';
    END

    IF @detail = N''
        THROW 51023, 'Nothing was selected to delete.', 1;

    -- The record of the deletion is saved in the same transaction: there is never one without the other.
    INSERT INTO dbo.tblAdminAudit (fstrAction, fstrWho, fdtmWhen, flngRecords, fstrDetail, fstrReason)
    VALUES ('DELETE', @fstrWho, @fdtmWhen, @total, STUFF(@detail, 1, 2, N''), LTRIM(RTRIM(@fstrReason)));

    COMMIT TRANSACTION;

    SELECT @total;
END
GO
