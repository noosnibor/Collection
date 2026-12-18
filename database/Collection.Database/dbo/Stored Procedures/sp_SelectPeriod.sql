CREATE PROCEDURE [dbo].[sp_SelectPeriod]
    @fstrLocationKey   VARCHAR(50),      -- a location code, or '*' for "all locations together"
    @fstrMoneyLocation VARCHAR(50),      -- the viewer's location: the currency amounts can be converted into
    @flngYear          INT,
    @fstrPeriodType    CHAR(1),          -- M, Q or Y
    @fblnViewerCurrency BIT = 0          -- 1 = show a single location's amounts in the viewer's currency too
AS
BEGIN
    SET NOCOUNT ON;

    -- "All locations" is always shown in the viewer's currency (each location's own currency would not add up).
    -- A single location is shown in its own currency, or in the viewer's currency when asked.
    DECLARE @convert BIT = CASE WHEN @fstrLocationKey = '*' OR @fblnViewerCurrency = 1 THEN 1 ELSE 0 END;
    DECLARE @shown   VARCHAR(50) = CASE WHEN @convert = 1 THEN @fstrMoneyLocation ELSE @fstrLocationKey END;
    DECLARE @today   DATE = CAST(SYSUTCDATETIME() AS DATE);

    -- The currency of a location is the one with rate 1 there; fall back to its users' currency.
    DECLARE @currency NVARCHAR(10) =
        COALESCE((SELECT TOP (1) s.fstrCurrency FROM dbo.tblCurrency s
                  WHERE s.flngVer = 0 AND s.fblnActive = 1 AND s.fstrLocation = @shown AND s.fcurAmount = 1
                    AND @today BETWEEN CAST(s.fdtmEffectiveFrom AS DATE) AND CAST(s.fdtmEffectiveTo AS DATE)
                  ORDER BY s.fdtmEffectiveFrom DESC),
                 (SELECT TOP (1) u.fstrCurrencyKey FROM dbo.tblUser u
                  WHERE u.fstrLocationKey = @shown AND u.flngVer = 0 ORDER BY u.fblnActive DESC));

    -- Every month / quarter / year of the chosen year, whether or not it has ever been closed.
    ;WITH n AS
    (
        SELECT TOP (CASE @fstrPeriodType WHEN 'M' THEN 12 WHEN 'Q' THEN 4 ELSE 1 END)
               CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS flngNumber
        FROM sys.all_objects
    ),
    r AS
    (
        SELECT n.flngNumber,
               CASE @fstrPeriodType WHEN 'M' THEN DATEFROMPARTS(@flngYear, n.flngNumber, 1)
                                    WHEN 'Q' THEN DATEFROMPARTS(@flngYear, (n.flngNumber - 1) * 3 + 1, 1)
                                    ELSE DATEFROMPARTS(@flngYear, 1, 1) END AS fdtmStart,
               CASE @fstrPeriodType WHEN 'M' THEN EOMONTH(DATEFROMPARTS(@flngYear, n.flngNumber, 1))
                                    WHEN 'Q' THEN EOMONTH(DATEFROMPARTS(@flngYear, n.flngNumber * 3, 1))
                                    ELSE DATEFROMPARTS(@flngYear, 12, 31) END AS fdtmEnd
        FROM n
    )
    SELECT @fstrLocationKey AS fstrLocationKey,
           @fstrPeriodType  AS fstrPeriodType,
           @flngYear        AS flngYear,
           r.flngNumber,
           r.fdtmStart,
           r.fdtmEnd,
           CAST(ISNULL(p.fblnClosed, 0) AS BIT) AS fblnClosed,
           p.fstrClosedBy,
           p.fdtmClosedOn,
           p.fstrReopenedBy,
           p.fdtmReopenedOn,
           p.fstrReason,
           ISNULL(t.flngRecords, 0)   AS flngRecords,
           ISNULL(t.fcurTotal, 0)     AS fcurTotal,
           @currency                  AS fstrCurrencyKey,
           ISNULL(t.flngRatesMissing, 0) AS flngRatesMissing,
           -- Every day of this period is covered by closed periods that apply to this scope
           -- (e.g. all three months of a quarter, or the same month closed for all locations).
           CAST(CASE WHEN NOT EXISTS
                (SELECT 1
                 FROM (SELECT TOP (DATEDIFF(DAY, r.fdtmStart, r.fdtmEnd) + 1)
                              DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, r.fdtmStart) AS d
                       FROM sys.all_objects) days
                 WHERE NOT EXISTS (SELECT 1 FROM dbo.tblPeriod z
                                   WHERE z.fstrLocationKey IN (@fstrLocationKey, '*') AND z.fblnClosed = 1
                                     AND days.d BETWEEN z.fdtmStart AND z.fdtmEnd))
                THEN 1 ELSE 0 END AS BIT) AS fblnCovered,
           -- Closed only because a bigger period (its quarter / year) covers it.
           lk.fstrLockedBy
    FROM r
    LEFT JOIN dbo.tblPeriod p
        ON  p.fstrLocationKey = @fstrLocationKey
        AND p.fstrPeriodType  = @fstrPeriodType
        AND p.flngYear        = @flngYear
        AND p.flngNumber      = r.flngNumber
    OUTER APPLY
    (
        -- Records: one location, or every location for "All". Amounts: converted into the viewer's currency
        -- (using the viewer location's rate on each transaction date) when @convert = 1.
        SELECT COUNT(*) AS flngRecords,
               SUM(v.fcurAmount) AS fcurTotal,
               SUM(CASE WHEN v.fblnMissing = 1 THEN 1 ELSE 0 END) AS flngRatesMissing
        FROM
        (
            SELECT CASE WHEN @convert = 0 OR c.fstrLocationKey = @fstrMoneyLocation THEN c.fcurLocalAmount
                        WHEN rt.fcurRate IS NOT NULL THEN CAST(ROUND(c.fcurLocalAmount * rt.fcurRate, 2) AS DECIMAL(18,2))
                        ELSE c.fcurLocalAmount END AS fcurAmount,
                   CASE WHEN @convert = 1 AND c.fstrLocationKey <> @fstrMoneyLocation AND rt.fcurRate IS NULL THEN 1 ELSE 0 END AS fblnMissing
            FROM dbo.tblCollection c
            OUTER APPLY (SELECT TOP (1) s.fstrCurrency AS fstrSource
                         FROM dbo.tblCurrency s
                         WHERE s.flngVer = 0 AND s.fblnActive = 1
                           AND s.fstrLocation = c.fstrLocationKey AND s.fcurAmount = 1
                           AND CAST(c.fdtmTransactionDate AS DATE) BETWEEN CAST(s.fdtmEffectiveFrom AS DATE) AND CAST(s.fdtmEffectiveTo AS DATE)
                         ORDER BY s.fdtmEffectiveFrom DESC) lc
            OUTER APPLY (SELECT TOP (1) rr.fcurAmount AS fcurRate
                         FROM dbo.tblCurrency rr
                         WHERE rr.flngVer = 0 AND rr.fblnActive = 1
                           AND rr.fstrLocation = @fstrMoneyLocation AND rr.fstrCurrency = lc.fstrSource
                           AND CAST(c.fdtmTransactionDate AS DATE) BETWEEN CAST(rr.fdtmEffectiveFrom AS DATE) AND CAST(rr.fdtmEffectiveTo AS DATE)
                         ORDER BY rr.fdtmEffectiveFrom DESC) rt
            WHERE (@fstrLocationKey = '*' OR c.fstrLocationKey = @fstrLocationKey)
              AND c.flngVer = 0
              AND c.fblnActive = 1
              AND CAST(c.fdtmTransactionDate AS DATE) BETWEEN r.fdtmStart AND r.fdtmEnd
        ) v
    ) t
    OUTER APPLY
    (
        SELECT TOP (1)
               CASE x.fstrPeriodType
                    WHEN 'Q' THEN 'Q' + CAST(x.flngNumber AS VARCHAR(2)) + ' ' + CAST(x.flngYear AS VARCHAR(4))
                    WHEN 'Y' THEN CAST(x.flngYear AS VARCHAR(4))
                    ELSE DATENAME(MONTH, x.fdtmStart) + ' ' + CAST(x.flngYear AS VARCHAR(4)) END
               + CASE WHEN x.fstrLocationKey = '*' AND @fstrLocationKey <> '*' THEN ' (all locations)' ELSE '' END AS fstrLockedBy
        FROM dbo.tblPeriod x
        WHERE x.fstrLocationKey IN (@fstrLocationKey, '*')
          AND x.fblnClosed = 1
          -- a bigger period, or the very same period closed for ALL locations while a single location is shown
          AND (x.fstrPeriodType <> @fstrPeriodType OR (x.fstrLocationKey = '*' AND @fstrLocationKey <> '*'))
          AND x.fdtmStart <= r.fdtmStart
          AND x.fdtmEnd   >= r.fdtmEnd
        ORDER BY DATEDIFF(DAY, x.fdtmStart, x.fdtmEnd) DESC
    ) lk
    ORDER BY r.flngNumber;
END
