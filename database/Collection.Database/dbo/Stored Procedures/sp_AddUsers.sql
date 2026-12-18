CREATE PROCEDURE [dbo].[sp_AddUsers]
    @flngKey            UNIQUEIDENTIFIER,
	@fstrUsername       NVARCHAR(50), 
    @fstrPassword       NVARCHAR(255),  
    @fstrFirstname      NVARCHAR(50), 
    @fstrLastname       NVARCHAR(50), 
    @fstrEmailAddress   NVARCHAR(50),
    @fstrLocationKey    NVARCHAR(10),
    @flngRoleKey        INT,
    @fstrCurrencyKey    NVARCHAR(10),
    @fblnActive         BIT,
    @fblnPasswordChanged BIT,
    @fdtmStart          DATETIME2(0),
    @fdtmEnd            DATETIME2(0),
    @fstrWho            NVARCHAR(50), 
    @fdtmWhen           DATETIME2(0)
AS
BEGIN

    BEGIN TRANSACTION;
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
    VALUES (@flngKey,
            0, 
            @fstrUsername, 
            @fstrPassword, 
            @fstrFirstname, 
            @fstrLastname, 
            @fstrEmailAddress, 
            @fstrLocationKey, 
            @flngRoleKey,
            @fstrCurrencyKey, 
            @fblnActive, 
            @fblnPasswordChanged, 
            @fdtmStart, 
            @fdtmEnd, 
            @fstrWho, 
            @fdtmWhen);
             COMMIT TRANSACTION;
END
