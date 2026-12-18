CREATE PROCEDURE [dbo].[sp_UpdateUser]
	@flngKey UNIQUEIDENTIFIER,
	@fstrUsername NVARCHAR(50), 
    @fstrPassword NVARCHAR(255),  
    @fstrFirstname NVARCHAR(50), 
    @fstrLastname NVARCHAR(50), 
    @fstrEmailAddress NVARCHAR(50), 
    @fstrLocationKey NVARCHAR(10),
    @flngRoleKey INT,
    @fstrCurrencyKey NVARCHAR(10),
    @fblnActive BIT, 
    @fblnPasswordChanged BIT,
    @fdtmStart DATETIME2(0),
    @fdtmEnd DATETIME2(0),
    @fstrWho NVARCHAR(50), 
    @fdtmWhen DATETIME2
AS
BEGIN
SET XACT_ABORT ON;
    BEGIN TRANSACTION;

      -- Overlap check: ignore the record being updated (flngKey <> @flngKey),
    -- only compare against other CURRENT records of the same currency/location.
    IF EXISTS (
        SELECT 1
        FROM dbo.tblUser WITH (UPDLOCK, HOLDLOCK)
        WHERE fstrUsername = @fstrUsername
        AND fstrLocationKey = @fstrLocationKey
        AND flngVer      = 0
        AND flngKey <> @flngKey
    )
    BEGIN
        ROLLBACK TRANSACTION;
        ;THROW 50001, 'That username already exist for that location', 1;
    END

     DECLARE @flngMaxVer INT;
    SET @flngMaxVer = (SELECT ISNULL(MAX(flngVer), 0)
                       FROM dbo.tblUser
                       WHERE flngKey = @flngKey) + 1;

     INSERT INTO tblUser(flngKey,
                        flngVer,
                        fstrUsername, 
                        fstrPassword,
                        fstrFirstname, 
                        fstrLastname, 
                        fstrEmailAddress, 
                        fstrLocationKey, 
                        flngRoleKey, 
                        fstrCurrencyKey, 
                        fblnActive, 
                        fblnPasswordChanged, 
                        fdtmStart, 
                        fdtmEnd, 
                        fstrWho, 
                        fdtmWhen)
    SELECT  flngKey,
            @flngMaxVer,
            fstrUsername, 
            fstrPassword,
            fstrFirstname, 
            fstrLastname, 
            fstrEmailAddress, 
            fstrLocationKey, 
            flngRoleKey, 
            fstrCurrencyKey, 
            fblnActive, 
            fblnPasswordChanged, 
            fdtmStart, 
            fdtmEnd, 
            fstrWho, 
            fdtmWhen
    FROM    tblUser     WHERE flngKey = @flngKey AND flngVer = 0


     UPDATE tblUser SET
       fstrFirstname        = @fstrFirstname,
       fstrLastname         = @fstrLastname,
       fstrEmailAddress     = @fstrEmailAddress,
       fstrUsername         = @fstrUsername,
       fstrPassword         = @fstrPassword,
       fstrLocationKey      = @fstrLocationKey,
       flngRoleKey          = @flngRoleKey,
       fstrCurrencyKey      = @fstrCurrencyKey,
       fblnActive           = @fblnActive,
       fblnPasswordChanged  = @fblnPasswordChanged,
       fdtmStart            = @fdtmStart,
       fdtmEnd              = @fdtmEnd,
       fstrWho              = @fstrWho,
       fdtmWhen             = @fdtmWhen
       WHERE flngKey    = @flngKey
       AND flngVer          = 0

        COMMIT TRANSACTION;
END
