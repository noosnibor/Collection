CREATE PROCEDURE [dbo].[sp_SelectPaymentType]
		@flngKey         UNIQUEIDENTIFIER = NULL,
    @fstrType        VARCHAR(50) = NULL,
	@fstrLocation    VARCHAR(50) = NULL,
    @fblnActive      BIT         = NULL
AS
BEGIN
	SET NOCOUNT ON;

    SELECT
        flngKey,
        fstrType,
        fstrLocation,
        fblnActive,
        fstrWho,
        fdtmWhen
    FROM tblPaymentType
    WHERE (@flngKey       IS NULL OR flngKey    = @flngKey)
    AND   (@fstrType       IS NULL OR fstrType    = @fstrType)
    AND (
            @fstrLocation IS NULL                 -- no location passed → return everything
            OR fstrLocation IS NULL               -- global record: visible to all locations
            OR fstrLocation = ''                  -- blank treated as global too
            OR fstrLocation = @fstrLocation       -- this location's own records
          )
    AND   (@fblnActive            IS NULL OR fblnActive         = @fblnActive)
    AND   flngver                                               = 0
END

