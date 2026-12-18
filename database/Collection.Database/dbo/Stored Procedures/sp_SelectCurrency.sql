CREATE PROCEDURE [dbo].[sp_SelectCurrency]
    @flngKey         UNIQUEIDENTIFIER = NULL,
    @fstrCurrency    VARCHAR(50) = NULL,
	@fstrLocation    VARCHAR(50) = NULL,
    @fblnActive      BIT         = NULL
AS
BEGIN
	SET NOCOUNT ON;

    SELECT
        flngKey,
        fstrCurrency,
        fstrCurrencyType,
        fstrLocation,
        fcurAmount,
        fblnActive,
        fstrWho,
        fdtmEffectiveFrom,
        fdtmEffectiveTo
    FROM tblCurrency
    WHERE (@flngKey       IS NULL OR flngKey    = @flngKey)
    AND   (@fstrCurrency       IS NULL OR fstrCurrency    = @fstrCurrency)
    AND   (@fstrLocation       IS NULL OR fstrLocation    = @fstrLocation)
    AND   (@fblnActive            IS NULL OR fblnActive         = @fblnActive)
    AND   flngver                                               = 0
END
