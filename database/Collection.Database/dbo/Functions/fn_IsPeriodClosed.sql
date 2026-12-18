CREATE FUNCTION [dbo].[fn_IsPeriodClosed]
(
    @fstrLocationKey VARCHAR(50),
    @fdtmDate        DATETIME2(0)
)
RETURNS BIT
AS
BEGIN
    -- 1 when a closed month / quarter / year covers the date, either for this location
    -- or for all locations ('*').
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.tblPeriod p
                             WHERE p.fstrLocationKey IN (@fstrLocationKey, '*')
                               AND p.fblnClosed = 1
                               AND CAST(@fdtmDate AS DATE) BETWEEN p.fdtmStart AND p.fdtmEnd)
                THEN 1 ELSE 0 END;
END
