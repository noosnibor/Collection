CREATE PROCEDURE [dbo].[sp_SelectSnapshotUser]
    @fdtmFrom DATETIME2(0)
AS
BEGIN
	SET NOCOUNT ON;

    SELECT
        fstrUsername,
        MAX(fstrFullName)        AS fstrFullName,
        MAX(fstrLocationKey)     AS fstrLocationKey,
        COUNT(*)                 AS flngSessionCount,
        MAX(fdtmLastActivity)    AS fdtmLastSeen
    FROM dbo.tblSnapshotSession
    WHERE fdtmLastActivity >= @fdtmFrom
    AND flngVer = 0
    GROUP BY fstrUsername
    ORDER BY MAX(fdtmLastActivity) DESC
END
