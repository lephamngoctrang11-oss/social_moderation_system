/* Run after 001_user_email_auth.sql against SocialModerationDB. */
USE SocialModerationDB;
GO

-- Keep legacy users with a usable default avatar and enforce the model's NOT NULL rule.
UPDATE dbo.Users
SET avatar_url = '/uploads/avatars/avata1.jpg'
WHERE avatar_url IS NULL;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints dc
    JOIN sys.columns c
      ON c.object_id = dc.parent_object_id
     AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID('dbo.Users')
      AND c.name = 'avatar_url'
)
    ALTER TABLE dbo.Users
      ADD CONSTRAINT DF_Users_avatar_url
      DEFAULT ('/uploads/avatars/avata1.jpg') FOR avatar_url;
GO

IF EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('dbo.Users')
      AND name = 'avatar_url'
      AND is_nullable = 1
)
    ALTER TABLE dbo.Users ALTER COLUMN avatar_url NVARCHAR(255) NOT NULL;
GO

-- RiskAssessment is modeled as one-to-one, so the database must enforce one row per user.
IF EXISTS (
    SELECT user_id FROM dbo.Risk_Assessments
    GROUP BY user_id
    HAVING COUNT(*) > 1
)
    THROW 51001, 'Risk_Assessments contains duplicate user_id values; resolve duplicates before applying this migration.', 1;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'UX_Risk_Assessments_user_id'
      AND object_id = OBJECT_ID('dbo.Risk_Assessments')
)
    CREATE UNIQUE INDEX UX_Risk_Assessments_user_id
      ON dbo.Risk_Assessments(user_id);
GO

-- Support the date and status filters used by the admin dashboard.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Users_created_at' AND object_id = OBJECT_ID('dbo.Users'))
    CREATE INDEX IX_Users_created_at ON dbo.Users(created_at);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Videos_created_at' AND object_id = OBJECT_ID('dbo.Videos'))
    CREATE INDEX IX_Videos_created_at ON dbo.Videos(created_at);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Warnings_status_created_at' AND object_id = OBJECT_ID('dbo.Warnings'))
    CREATE INDEX IX_Warnings_status_created_at ON dbo.Warnings(status, created_at);
GO
