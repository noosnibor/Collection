CREATE TABLE [dbo].[tblAdminAudit]
(
    -- Permanent history of everything done on the Database Admin page. Rows are only ever added:
    -- sp_DeleteAllRecords never touches this table, not even when every group is selected.
    [flngId]       BIGINT IDENTITY(1,1) NOT NULL,
    [fstrAction]   VARCHAR(10)    NOT NULL,    -- QUERY or DELETE
    [fstrWho]      NVARCHAR(50)   NOT NULL,
    [fdtmWhen]     DATETIME2(0)   NOT NULL,    -- UTC
    [flngRecords]  BIGINT         NULL,        -- records removed (DELETE only)
    [fstrDetail]   NVARCHAR(4000) NOT NULL,    -- the query text, or the groups that were cleared
    [fstrReason]   NVARCHAR(250)  NULL,        -- why (DELETE only)

    CONSTRAINT PK_tblAdminAudit PRIMARY KEY CLUSTERED ([flngId]),
    CONSTRAINT CK_tblAdminAudit_Action CHECK ([fstrAction] IN ('QUERY', 'DELETE'))
)
GO
CREATE NONCLUSTERED INDEX IX_tblAdminAudit_Action
    ON [dbo].[tblAdminAudit] ([fstrAction], [flngId] DESC);
GO
