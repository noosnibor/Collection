CREATE PROCEDURE [dbo].[sp_SelectEndOfDay]
	 @fstrLocation AS NVARCHAR(50) = NULL,
     @fdtmTransactionStartDate AS DATETIME2(0) = NULL,
     @fdtmTransactionEndDate AS DATETIME2(0) = NULL,
     @fstrReportLocation AS NVARCHAR(50) = NULL   -- viewer's location: amounts are converted into its currency
AS
BEGIN
SELECT CAST(c.fdtmTransactionDate AS DATE) AS fdtmTransactionDate,
       SUM(CASE WHEN @fstrReportLocation IS NULL OR c.fstrLocationKey = @fstrReportLocation THEN c.fcurLocalAmount
                WHEN rt.fcurRate IS NOT NULL THEN CAST(ROUND(c.fcurLocalAmount * rt.fcurRate, 2) AS DECIMAL(18,2))
                ELSE c.fcurLocalAmount END) AS fcurLocalAmount,
       CAST(MAX(CASE WHEN @fstrReportLocation IS NOT NULL AND c.fstrLocationKey <> @fstrReportLocation AND rt.fcurRate IS NULL
                     THEN 1 ELSE 0 END) AS BIT) AS fblnRateMissing,
       c.flngCollectionNumber,
       ct.fstrType AS fstrCollectionName,   
       l.fstrDescription AS fstrLocationName,
       c.fstrLocationKey
FROM tblCollection c

INNER JOIN tblCollectionType ct
ON ct.flngKey = c.flngCollectionTypeKey
AND ct.flngVer = 0

INNER JOIN tblLocation l
ON l.fstrLocation = c.fstrLocationKey
AND l.flngVer = 0

-- Convert into the VIEWER'S currency. A row entered at another location is stored in that location's
-- own currency (e.g. CAN at the Canada branch). Its currency is the one with rate 1 at that location,
-- and the viewer's location holds the rate to convert it (e.g. CAN -> JMD = 109 at HQ) on the transaction date.
OUTER APPLY (SELECT TOP (1) s.fstrCurrency AS fstrSource
             FROM dbo.tblCurrency s
             WHERE s.flngVer = 0 AND s.fblnActive = 1
               AND s.fstrLocation = c.fstrLocationKey AND s.fcurAmount = 1
               AND CAST(c.fdtmTransactionDate AS DATE) BETWEEN CAST(s.fdtmEffectiveFrom AS DATE) AND CAST(s.fdtmEffectiveTo AS DATE)
             ORDER BY s.fdtmEffectiveFrom DESC) lc
OUTER APPLY (SELECT TOP (1) r.fcurAmount AS fcurRate
             FROM dbo.tblCurrency r
             WHERE r.flngVer = 0 AND r.fblnActive = 1
               AND r.fstrLocation = @fstrReportLocation AND r.fstrCurrency = lc.fstrSource
               AND CAST(c.fdtmTransactionDate AS DATE) BETWEEN CAST(r.fdtmEffectiveFrom AS DATE) AND CAST(r.fdtmEffectiveTo AS DATE)
             ORDER BY r.fdtmEffectiveFrom DESC) rt


WHERE (@fstrLocation IS NULL OR fstrLocationKey    = @fstrLocation)
AND (CAST(@fdtmTransactionStartDate AS DATE) IS NULL OR CAST(fdtmTransactionDate AS DATE)    >= CAST(@fdtmTransactionStartDate AS DATE))
AND (CAST(@fdtmTransactionEndDate AS DATE) IS NULL OR CAST(fdtmTransactionDate AS DATE)    <= CAST(@fdtmTransactionEndDate AS DATE))
AND c.flngVer = 0
AND c.fblnActive = 1

GROUP BY CAST(c.fdtmTransactionDate AS DATE), c.flngCollectionNumber, ct.fstrType, l.fstrDescription,
       c.fstrLocationKey

END
