/* Run once against SocialModerationDB before using the user auth endpoints. */
USE SocialModerationDB;
GO

IF COL_LENGTH('dbo.Users', 'email') IS NULL
    ALTER TABLE dbo.Users ADD email NVARCHAR(255) NULL;
GO

IF COL_LENGTH('dbo.Users', 'password_hash') IS NULL
    ALTER TABLE dbo.Users ADD password_hash NVARCHAR(255) NULL;
GO

IF COL_LENGTH('dbo.Users', 'email_verified') IS NULL
    ALTER TABLE dbo.Users ADD email_verified BIT NOT NULL
        CONSTRAINT DF_Users_email_verified DEFAULT (0) WITH VALUES;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'UX_Users_email' AND object_id = OBJECT_ID('dbo.Users')
)
    CREATE UNIQUE INDEX UX_Users_email ON dbo.Users(email)
        WHERE email IS NOT NULL;
GO

IF OBJECT_ID('dbo.User_Email_OTPs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.User_Email_OTPs (
        email NVARCHAR(255) NOT NULL PRIMARY KEY,
        username NVARCHAR(50) NOT NULL,
        display_name NVARCHAR(100) NOT NULL,
        password_hash NVARCHAR(255) NOT NULL,
        code_hash NVARCHAR(64) NOT NULL,
        expires_at DATETIME NOT NULL,
        attempts INT NOT NULL CONSTRAINT DF_User_Email_OTPs_attempts DEFAULT (0),
        updated_at DATETIME NOT NULL
    );
END;
GO
