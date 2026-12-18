CREATE PROCEDURE [dbo].[sp_SelectDetailReport]
	 @fstrLocation AS NVARCHAR(50) = NULL,
     @fstrFirstname AS NVARCHAR(50) = NULL,
     @fstrLastname AS NVARCHAR(50) = NULL,
     @fdtmTransactionStartDate AS DATETIME2(0) = NULL,
     @fdtmTransactionEndDate AS DATETIME2(0) = NULL,
     @flngMemberType AS UNIQUEIDENTIFIER = NULL,
     @flngCollectionType AS UNIQUEIDENTIFIER = NULL,
     @flngPaymentType AS UNIQUEIDENTIFIER = NULL,
     @fstrCurrencyType AS NVARCHAR(50) = NULL,
     @fcurAmountFrom AS DECIMAL(18,2) = NULL,
     @fcurAmountTo AS DECIMAL(18,2) = NULL,
     @flngCollectionNumber INT = NULL,
     @fstrWho AS VARCHAR(50) = NULL,
     @fstrReportLocation AS NVARCHAR(50) = NULL   -- viewer's location: amounts are converted into its currency
AS
BEGIN
SELECT c.fstrFirstname,
       c.fstrLastname,
       c.fstrEmailAddress,
       c.fdtmTransactionDate,
       c.flngCollectionNumber,
       m.fstrType AS fstrMemberTypeKey,
       ct.fstrType AS fstrCollectionTypeKey,
       p.fstrType AS fstrPaymentTypeKey,
       c.fstrCurrencyKey,
       c.fcurAmount,
       CASE WHEN @fstrReportLocation IS NULL OR c.fstrLocationKey = @fstrReportLocation THEN c.fcurLocalAmount
            WHEN rt.fcurRate IS NOT NULL THEN CAST(ROUND(c.fcurLocalAmount * rt.fcurRate, 2) AS DECIMAL(18,2))
            ELSE c.fcurLocalAmount END AS fcurLocalAmount,
       CAST(CASE WHEN @fstrReportLocation IS NOT NULL AND c.fstrLocationKey <> @fstrReportLocation AND rt.fcurRate IS NULL
                 THEN 1 ELSE 0 END AS BIT) AS fblnRateMissing,
       c.fblnActive,
       c.fstrLocationKey,
       c.fstrWho,
       c.fdtmWhen
FROM tblCollection c

INNER JOIN tblMemberType m
ON m.flngKey = c.flngMemberTypeKey
AND m.flngVer = 0

INNER JOIN tblCollectionType ct
ON ct.flngKey = c.flngCollectionTypeKey
AND ct.flngVer = 0

INNER JOIN tblPaymentType p
ON p.flngKey = c.flngPaymentTypeKey
AND p.flngVer = 0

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
AND (@fstrFirstname IS NULL OR fstrFirstname LIKE @fstrFirstname+'%' )
AND (@fstrLastname IS NULL OR fstrLastname LIKE @fstrLastname+'%' )
AND (CAST(@fdtmTransactionStartDate AS DATE) IS NULL OR CAST(fdtmTransactionDate AS DATE)    >= CAST(@fdtmTransactionStartDate AS DATE))
AND (CAST(@fdtmTransactionEndDate AS DATE) IS NULL OR CAST(fdtmTransactionDate AS DATE)    <= CAST(@fdtmTransactionEndDate AS DATE))
AND (@flngCollectionType IS NULL OR ct.flngKey = @flngCollectionType)
AND (@flngPaymentType IS NULL OR p.flngKey = @flngPaymentType)
AND (@flngMemberType IS NULL OR m.flngKey = @flngMemberType)
AND (@fstrCurrencyType IS NULL OR fstrCurrencyKey = @fstrCurrencyType)
AND (@fcurAmountFrom IS NULL OR fcurLocalAmount >= @fcurAmountFrom)
AND (@fcurAmountTo IS NULL OR fcurLocalAmount <= @fcurAmountTo)
AND (@flngCollectionNumber IS NULL OR flngCollectionNumber    = @flngCollectionNumber)
AND (@fstrWho IS NULL OR c.fstrWho    = @fstrWho)
AND c.flngVer = 0
AND c.fblnActive = 1
END
