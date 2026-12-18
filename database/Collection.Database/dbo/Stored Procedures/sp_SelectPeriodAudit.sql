CREATE PROCEDURE [dbo].[sp_SelectPeriodAudit]
    @fstrLocationKey VARCHAR(50) = '*',   -- '*' = history of every location
    @flngYear        INT = NULL,
    @flngTop         INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (@flngTop)
           a.flngId,
           a.fstrLocationKey,
           a.fstrPeriodType,
           a.flngYear,
           a.flngNumber,
           a.fstrAction,
           a.fstrWho,
           a.fdtmWhen,
           a.fstrReason
    FROM dbo.tblPeriodAudit a
    WHERE (@fstrLocationKey = '*' OR a.fstrLocationKey IN (@fstrLocationKey, '*'))
      AND (@flngYear IS NULL OR a.flngYear = @flngYear)
    ORDER BY a.flngId DESC;
END
