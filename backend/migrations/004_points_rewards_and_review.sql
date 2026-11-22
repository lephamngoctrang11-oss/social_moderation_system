/* Run once after migrations 001, 002 and 003. */
USE SocialModerationDB;
GO

/* Points keep the existing 100-point starting balance but can grow to 1000. */
DECLARE @drop_account_score_checks NVARCHAR(MAX) = N'';
SELECT @drop_account_score_checks = @drop_account_score_checks
    + N'ALTER TABLE dbo.Users DROP CONSTRAINT ' + QUOTENAME(name) + N';'
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('dbo.Users')
  AND definition LIKE '%account_score%';
IF LEN(@drop_account_score_checks) > 0
    EXEC sys.sp_executesql @drop_account_score_checks;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_Users_account_score')
    ALTER TABLE dbo.Users WITH CHECK
      ADD CONSTRAINT CK_Users_account_score CHECK (account_score BETWEEN 0 AND 1000);
GO

IF OBJECT_ID('dbo.Points_Ledger', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Points_Ledger (
        ledger_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id INT NOT NULL REFERENCES dbo.Users(user_id) ON DELETE CASCADE,
        points_delta INT NOT NULL,
        action_type NVARCHAR(30) NOT NULL,
        reference_id INT NOT NULL,
        description NVARCHAR(150) NOT NULL,
        created_at DATETIME NOT NULL DEFAULT GETDATE(),
        CONSTRAINT UQ_Points_Ledger_user_action_ref UNIQUE (user_id, action_type, reference_id),
        CONSTRAINT CK_Points_Ledger_nonzero CHECK (points_delta <> 0)
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Points_Ledger_user_created' AND object_id = OBJECT_ID('dbo.Points_Ledger'))
    CREATE INDEX IX_Points_Ledger_user_created ON dbo.Points_Ledger(user_id, created_at DESC);
GO
