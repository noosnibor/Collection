CREATE TABLE [dbo].[tblPeriodAudit]
(
    -- Permanent history of every close and reopen. Rows are only ever added.
    [flngId]          BIGINT IDENTITY(1,1) NOT NULL,
    [fstrLocationKey] VARCHAR(50)   NOT NULL,    -- a location code, or '*' = all locations
    [fstrPeriodType]  CHAR(1)       NOT NULL,
    [flngYear]        INT           NOT NULL,
    [flngNumber]      INT           NOT NULL,
    [fstrAction]      VARCHAR(10)   NOT NULL,    -- CLOSE or REOPEN
    [fstrWho]         NVARCHAR(50)  NOT NULL,
    [fdtmWhen]        DATETIME2(0)  NOT NULL,
    [fstrReason]      NVARCHAR(250) NULL,

    CONSTRAINT PK_tblPeriodAudit PRIMARY KEY CLUSTERED ([flngId]),
    CONSTRAINT CK_tblPeriodAudit_Action CHECK ([fstrAction] IN ('CLOSE', 'REOPEN'))
)
GO
CREATE NONCLUSTERED INDEX IX_tblPeriodAudit_Location
    ON [dbo].[tblPeriodAudit] ([fstrLocationKey], [flngYear], [flngId] DESC);
GO
