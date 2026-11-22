/* Run once against SocialModerationDB after migrations 001 and 002. */
USE SocialModerationDB;
GO

IF COL_LENGTH('dbo.Users', 'account_score') IS NULL
BEGIN
    ALTER TABLE dbo.Users
      ADD account_score INT NOT NULL
        CONSTRAINT DF_Users_account_score DEFAULT (100);
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_Users_account_score')
    ALTER TABLE dbo.Users WITH CHECK
      ADD CONSTRAINT CK_Users_account_score CHECK (account_score BETWEEN 0 AND 100);
GO

IF COL_LENGTH('dbo.Comments', 'moderation_status') IS NULL
BEGIN
    ALTER TABLE dbo.Comments
      ADD moderation_status NVARCHAR(20) NOT NULL
        CONSTRAINT DF_Comments_moderation_status DEFAULT ('APPROVED');
END;
GO

IF COL_LENGTH('dbo.Comments', 'deleted_at') IS NULL
    ALTER TABLE dbo.Comments ADD deleted_at DATETIME NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_Comments_moderation_status')
    ALTER TABLE dbo.Comments WITH CHECK
      ADD CONSTRAINT CK_Comments_moderation_status
      CHECK (moderation_status IN ('APPROVED', 'PENDING', 'HIDDEN'));
GO

IF COL_LENGTH('dbo.AI_Analysis', 'moderation_decision') IS NULL
    ALTER TABLE dbo.AI_Analysis ADD moderation_decision NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.AI_Analysis', 'account_score_delta') IS NULL
    ALTER TABLE dbo.AI_Analysis ADD account_score_delta INT NOT NULL
      CONSTRAINT DF_AI_Analysis_account_score_delta DEFAULT (0);
GO
IF COL_LENGTH('dbo.AI_Analysis', 'model_version') IS NULL
    ALTER TABLE dbo.AI_Analysis ADD model_version NVARCHAR(100) NULL;
GO

IF COL_LENGTH('dbo.Risk_Assessments', 'total_ai_flags') IS NULL
    ALTER TABLE dbo.Risk_Assessments ADD total_ai_flags INT NOT NULL
      CONSTRAINT DF_Risk_Assessments_total_ai_flags DEFAULT (0);
GO

IF OBJECT_ID('dbo.Video_Likes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Video_Likes (
        like_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id INT NOT NULL REFERENCES dbo.Users(user_id),
        video_id INT NOT NULL REFERENCES dbo.Videos(video_id),
        created_at DATETIME NOT NULL DEFAULT GETDATE(),
        CONSTRAINT UQ_Video_Likes_user_video UNIQUE (user_id, video_id)
    );
END;
GO

IF OBJECT_ID('dbo.Saved_Videos', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Saved_Videos (
        saved_video_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id INT NOT NULL REFERENCES dbo.Users(user_id),
        video_id INT NOT NULL REFERENCES dbo.Videos(video_id),
        created_at DATETIME NOT NULL DEFAULT GETDATE(),
        CONSTRAINT UQ_Saved_Videos_user_video UNIQUE (user_id, video_id)
    );
END;
GO

IF OBJECT_ID('dbo.User_Notifications', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.User_Notifications (
        notification_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id INT NOT NULL REFERENCES dbo.Users(user_id),
        comment_id INT NULL REFERENCES dbo.Comments(comment_id),
        title NVARCHAR(150) NOT NULL,
        message NVARCHAR(MAX) NOT NULL,
        is_read BIT NOT NULL DEFAULT (0),
        created_at DATETIME NOT NULL DEFAULT GETDATE()
    );
END;
GO

IF OBJECT_ID('dbo.Admin_Notifications', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Admin_Notifications (
        notification_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        admin_id INT NULL REFERENCES dbo.Admin_Users(admin_id),
        warning_id INT NULL REFERENCES dbo.Warnings(warning_id),
        title NVARCHAR(150) NOT NULL,
        message NVARCHAR(MAX) NOT NULL,
        is_read BIT NOT NULL DEFAULT (0),
        created_at DATETIME NOT NULL DEFAULT GETDATE()
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Video_Likes_video_id' AND object_id = OBJECT_ID('dbo.Video_Likes'))
    CREATE INDEX IX_Video_Likes_video_id ON dbo.Video_Likes(video_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Saved_Videos_user_id' AND object_id = OBJECT_ID('dbo.Saved_Videos'))
    CREATE INDEX IX_Saved_Videos_user_id ON dbo.Saved_Videos(user_id);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_User_Notifications_user_read' AND object_id = OBJECT_ID('dbo.User_Notifications'))
    CREATE INDEX IX_User_Notifications_user_read ON dbo.User_Notifications(user_id, is_read, created_at DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Admin_Notifications_admin_read' AND object_id = OBJECT_ID('dbo.Admin_Notifications'))
    CREATE INDEX IX_Admin_Notifications_admin_read ON dbo.Admin_Notifications(admin_id, is_read, created_at DESC);
GO
