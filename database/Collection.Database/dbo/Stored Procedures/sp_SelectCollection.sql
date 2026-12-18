CREATE PROCEDURE [dbo].[sp_SelectCollection]
    @flngKey UNIQUEIDENTIFIER = NULL,
	@fstrLocationKey		VARCHAR(50) = NULL,
	@fdtmTransactionDate	DATETIME2(0)		= NULL
AS
BEGIN
	SET NOCOUNT ON;
	SELECT * 
	FROM tblCollection
	WHERE	(@fstrLocationKey	IS NULL OR fstrLocationKey = @fstrLocationKey)
	AND		(CAST(@fdtmTransactionDate AS DATE)	IS NULL OR CAST(fdtmTransactionDate AS DATE) = CAST(@fdtmTransactionDate AS DATE))
	AND		(@flngKey	IS NULL OR flngKey = @flngKey)
	AND		flngVer	= 0
END
