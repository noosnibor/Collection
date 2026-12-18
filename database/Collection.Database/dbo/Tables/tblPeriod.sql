CREATE TABLE [dbo].[tblPeriod]
(
    -- One row per period that has EVER been closed (a month, a quarter or a year) for one location, or for ALL locations when fstrLocationKey = '*'.
    -- A period with no row has never been closed.
    [fstrLocationKey]  VARCHAR(50)   NOT NULL,   -- a location code, or '*' = all locations
    [fstrPeriodType]   CHAR(1)       NOT NULL,   -- M = month, Q = quarter, Y = year
    [flngYear]         INT           NOT NULL,
    [flngNumber]       INT           NOT NULL,   -- month 1-12, quarter 1-4, year always 1
    [fdtmStart]        DATE          NOT NULL,
    [fdtmEnd]          DATE          NOT NULL,
    [fblnClosed]       BIT           NOT NULL,   -- 1 = locked, 0 = reopened
    [fstrClosedBy]     NVARCHAR(50)  NOT NULL,
    [fdtmClosedOn]     DATETIME2(0)  NOT NULL,
    [fstrReopenedBy]   NVARCHAR(50)  NULL,
    [fdtmReopenedOn]   DATETIME2(0)  NULL,
    [fstrReason]       NVARCHAR(250) NULL,       -- why it was last reopened

    CONSTRAINT PK_tblPeriod PRIMARY KEY CLUSTERED ([fstrLocationKey], [fstrPeriodType], [flngYear], [flngNumber]),
    CONSTRAINT CK_tblPeriod_Type  CHECK ([fstrPeriodType] IN ('M', 'Q', 'Y')),
    CONSTRAINT CK_tblPeriod_Range CHECK ([fdtmStart] <= [fdtmEnd])
)
GO
-- Fast "is this date locked?" look-up used by the collection procedures.
CREATE NONCLUSTERED INDEX IX_tblPeriod_Closed
    ON [dbo].[tblPeriod] ([fstrLocationKey], [fdtmStart], [fdtmEnd])
    WHERE [fblnClosed] = 1;
GO
