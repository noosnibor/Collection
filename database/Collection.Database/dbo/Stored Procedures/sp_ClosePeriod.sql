CREATE PROCEDURE [dbo].[sp_ClosePeriod]
    @fstrLocationKey VARCHAR(50),      -- a location code, or '*' for all locations
    @fstrPeriodType  CHAR(1),          -- M, Q or Y
    @flngYear        INT,
    @flngNumber      INT,              -- month 1-12, quarter 1-4, or 1 for a year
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

    IF @start > CAST(SYSUTCDATETIME() AS DATE)
        THROW 51003, 'A period that has not started yet cannot be closed.', 1;

    -- Already locked, either on its own or because a bigger period covers it.
    IF EXISTS (SELECT 1 FROM dbo.tblPeriod p
               WHERE p.fstrLocationKey IN (@fstrLocationKey, '*') AND p.fblnClosed = 1
                 AND p.fdtmStart <= @start AND p.fdtmEnd >= @end)
        THROW 51004, 'This period is already closed.', 1;

    -- Keep the books continuous: nothing before this period may still be open.
    IF EXISTS (SELECT 1 FROM dbo.tblCollection c
               WHERE c.flngVer = 0 AND c.fblnActive = 1
                 AND (@fstrLocationKey = '*' OR c.fstrLocationKey = @fstrLocationKey)
                 AND CAST(c.fdtmTransactionDate AS DATE) < @start
                 AND dbo.fn_IsPeriodClosed(c.fstrLocationKey, c.fdtmTransactionDate) = 0)
        THROW 51005, 'Earlier transactions are still open. Close the earlier period first.', 1;

    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM dbo.tblPeriod
               WHERE fstrLocationKey = @fstrLocationKey AND fstrPeriodType = @fstrPeriodType
                 AND flngYear = @flngYear AND flngNumber = @flngNumber)
        UPDATE dbo.tblPeriod
           SET fblnClosed = 1, fstrClosedBy = @fstrWho, fdtmClosedOn = @fdtmWhen
         WHERE fstrLocationKey = @fstrLocationKey AND fstrPeriodType = @fstrPeriodType
           AND flngYear = @flngYear AND flngNumber = @flngNumber;
    ELSE
        INSERT INTO dbo.tblPeriod (fstrLocationKey, fstrPeriodType, flngYear, flngNumber, fdtmStart, fdtmEnd,
                                   fblnClosed, fstrClosedBy, fdtmClosedOn)
        VALUES (@fstrLocationKey, @fstrPeriodType, @flngYear, @flngNumber, @start, @end, 1, @fstrWho, @fdtmWhen);

    INSERT INTO dbo.tblPeriodAudit (fstrLocationKey, fstrPeriodType, flngYear, flngNumber, fstrAction, fstrWho, fdtmWhen, fstrReason)
    VALUES (@fstrLocationKey, @fstrPeriodType, @flngYear, @flngNumber, 'CLOSE', @fstrWho, @fdtmWhen, NULL);

    COMMIT TRANSACTION;
END
