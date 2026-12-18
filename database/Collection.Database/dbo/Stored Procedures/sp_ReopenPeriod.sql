CREATE PROCEDURE [dbo].[sp_ReopenPeriod]
    @fstrLocationKey VARCHAR(50),      -- a location code, or '*' for all locations
    @fstrPeriodType  CHAR(1),          -- M, Q or Y
    @flngYear        INT,
    @flngNumber      INT,
    @fstrReason      NVARCHAR(250),
    @fstrWho         NVARCHAR(50),
    @fdtmWhen        DATETIME2(0),
    @fblnSystemAdmin BIT = 0           -- 1 = the built-in System Admin (configured on the server, not in tblUser)
AS
BEGIN
    SET NOCOUNT OFF;
    SET XACT_ABORT ON;

    -- Only an active Administrator (role 1) or System Admin (role 6) may do this.
    -- The check is repeated here so it holds even if someone calls the procedure directly.
    IF ISNULL(@fblnSystemAdmin, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.tblUser u
                   WHERE u.fstrUsername = @fstrWho AND u.flngVer = 0 AND u.fblnActive = 1
                     AND u.flngRoleKey IN (1, 6))
        THROW 51001, 'Only an administrator can close or reopen a financial period.', 1;

    IF @fstrPeriodType NOT IN ('M', 'Q', 'Y')
       OR LEN(ISNULL(@fstrLocationKey, '')) = 0
       OR (@fstrPeriodType = 'M' AND @flngNumber NOT BETWEEN 1 AND 12)
       OR (@fstrPeriodType = 'Q' AND @flngNumber NOT BETWEEN 1 AND 4)
       OR (@fstrPeriodType = 'Y' AND @flngNumber <> 1)
        THROW 51002, 'That is not a valid period.', 1;

    DECLARE @start DATE = CASE @fstrPeriodType WHEN 'M' THEN DATEFROMPARTS(@flngYear, @flngNumber, 1)
                                               WHEN 'Q' THEN DATEFROMPARTS(@flngYear, (@flngNumber - 1) * 3 + 1, 1)
                                               ELSE DATEFROMPARTS(@flngYear, 1, 1) END;
    DECLARE @end   DATE = CASE @fstrPeriodType WHEN 'M' THEN EOMONTH(@start)
                                               WHEN 'Q' THEN EOMONTH(DATEADD(MONTH, 2, @start))
                                               ELSE DATEFROMPARTS(@flngYear, 12, 31) END;

    IF LEN(LTRIM(RTRIM(ISNULL(@fstrReason, '')))) < 5
        THROW 51006, 'Please give a reason (at least 5 characters) for reopening the period.', 1;

    -- A month or quarter locked only because its quarter / year is closed must be reopened through that bigger period.
    IF NOT EXISTS (SELECT 1 FROM dbo.tblPeriod
                   WHERE fstrLocationKey = @fstrLocationKey AND fstrPeriodType = @fstrPeriodType
                     AND flngYear = @flngYear AND flngNumber = @flngNumber AND fblnClosed = 1)
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.tblPeriod x
                   WHERE x.fstrLocationKey IN (@fstrLocationKey, '*') AND x.fblnClosed = 1
                     AND x.fdtmStart <= @start AND x.fdtmEnd >= @end)
            THROW 51007, 'This period is locked by a bigger closed period (its quarter or year) or because it was closed for all locations. Reopen that one first (choose "All locations" if it was closed for all).', 1;

        THROW 51008, 'This period is not closed.', 1;
    END

    -- Reopening a month / quarter is not allowed while a bigger period around it is still closed.
    IF EXISTS (SELECT 1 FROM dbo.tblPeriod x
               WHERE x.fstrLocationKey IN (@fstrLocationKey, '*') AND x.fblnClosed = 1
                 AND x.fstrPeriodType <> @fstrPeriodType
                 AND x.fdtmStart <= @start AND x.fdtmEnd >= @end)
        THROW 51007, 'This period is locked by a bigger closed period (its quarter or year) or because it was closed for all locations. Reopen that one first (choose "All locations" if it was closed for all).', 1;

    BEGIN TRANSACTION;

    UPDATE dbo.tblPeriod
       SET fblnClosed = 0, fstrReopenedBy = @fstrWho, fdtmReopenedOn = @fdtmWhen, fstrReason = LTRIM(RTRIM(@fstrReason))
     WHERE fstrLocationKey = @fstrLocationKey AND fstrPeriodType = @fstrPeriodType
       AND flngYear = @flngYear AND flngNumber = @flngNumber;

    INSERT INTO dbo.tblPeriodAudit (fstrLocationKey, fstrPeriodType, flngYear, flngNumber, fstrAction, fstrWho, fdtmWhen, fstrReason)
    VALUES (@fstrLocationKey, @fstrPeriodType, @flngYear, @flngNumber, 'REOPEN', @fstrWho, @fdtmWhen, LTRIM(RTRIM(@fstrReason)));

    COMMIT TRANSACTION;
END
