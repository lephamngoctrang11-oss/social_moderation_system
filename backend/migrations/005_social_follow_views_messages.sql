USE SocialModerationDB;
GO
IF OBJECT_ID('dbo.User_Follows', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.User_Follows (
        follow_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        follower_id INT NOT NULL REFERENCES dbo.Users(user_id) ON DELETE CASCADE,
        followed_id INT NOT NULL REFERENCES dbo.Users(user_id),
        created_at DATETIME NOT NULL DEFAULT GETDATE(),
        CONSTRAINT UQ_User_Follows_pair UNIQUE(follower_id, followed_id),
        CONSTRAINT CK_User_Follows_not_self CHECK(follower_id <> followed_id)
    );
    CREATE INDEX IX_User_Follows_followed ON dbo.User_Follows(followed_id, created_at DESC);
END;
GO
IF OBJECT_ID('dbo.Video_Views', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Video_Views (
        view_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        user_id INT NOT NULL REFERENCES dbo.Users(user_id),
        video_id INT NOT NULL REFERENCES dbo.Videos(video_id),
        viewed_at DATETIME NOT NULL DEFAULT GETDATE(),
        CONSTRAINT UQ_Video_Views_user_video UNIQUE(user_id, video_id)
    );
    CREATE INDEX IX_Video_Views_video ON dbo.Video_Views(video_id, viewed_at DESC);
END;
GO
IF OBJECT_ID('dbo.Direct_Messages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Direct_Messages (
        message_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        sender_id INT NOT NULL REFERENCES dbo.Users(user_id),
        recipient_id INT NOT NULL REFERENCES dbo.Users(user_id),
        video_id INT NULL REFERENCES dbo.Videos(video_id) ON DELETE SET NULL,
        message_text NVARCHAR(MAX) NULL,
        created_at DATETIME NOT NULL DEFAULT GETDATE()
    );
    CREATE INDEX IX_Direct_Messages_recipient ON dbo.Direct_Messages(recipient_id, created_at DESC);
    CREATE INDEX IX_Direct_Messages_sender ON dbo.Direct_Messages(sender_id, created_at DESC);
END;
GO


