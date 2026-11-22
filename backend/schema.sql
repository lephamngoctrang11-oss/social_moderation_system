CREATE DATABASE SocialModerationDB;
GO

USE SocialModerationDB;
GO

-- 2. Bảng Users (Tài khoản người dùng)
CREATE TABLE Users (
    user_id INT IDENTITY(1,1) PRIMARY KEY,
    username NVARCHAR(50) NOT NULL UNIQUE,
    email NVARCHAR(255) NULL,
    password_hash NVARCHAR(255) NULL,
    email_verified BIT NOT NULL DEFAULT 0,
    display_name NVARCHAR(100) NOT NULL,
    avatar_url NVARCHAR(255) NOT NULL DEFAULT '/uploads/avatars/avata1.jpg',
    status NVARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'warned', 'restricted', 'banned')),
    account_score INT NOT NULL DEFAULT 100 CHECK (account_score BETWEEN 0 AND 1000),
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    updated_at DATETIME NOT NULL DEFAULT GETDATE()
);
CREATE UNIQUE INDEX UX_Users_email ON Users(email) WHERE email IS NOT NULL;

-- Pending registrations. OTP values are stored as keyed hashes, never as plain text.
CREATE TABLE User_Email_OTPs (
    email NVARCHAR(255) NOT NULL PRIMARY KEY,
    username NVARCHAR(50) NOT NULL,
    display_name NVARCHAR(100) NOT NULL,
    password_hash NVARCHAR(255) NOT NULL,
    code_hash NVARCHAR(64) NOT NULL,
    expires_at DATETIME NOT NULL,
    attempts INT NOT NULL DEFAULT 0,
    updated_at DATETIME NOT NULL
);

-- 3. Bảng Videos (Phiên bản mở rộng hỗ trợ App kiểu TikTok)
CREATE TABLE Videos (
    video_id INT IDENTITY(1,1) PRIMARY KEY,
    owner_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id) ON DELETE CASCADE,
    title NVARCHAR(255) NOT NULL,
    description NVARCHAR(MAX) NULL,             -- Nội dung mô tả video (Caption)
    video_url NVARCHAR(255) NULL,               -- Link tới file MP4 (S3, Firebase...)
    thumbnail_url NVARCHAR(255) NULL,           -- Link ảnh bìa video 
    duration INT NULL,                          -- Thời lượng video (giây)
    views_count INT NOT NULL DEFAULT 0,
    likes_count INT NOT NULL DEFAULT 0,
    status NVARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('pending', 'active', 'flagged', 'banned')),
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Video_Likes (
    like_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    video_id INT NOT NULL FOREIGN KEY REFERENCES Videos(video_id),
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UQ_Video_Likes_user_video UNIQUE (user_id, video_id)
);

CREATE TABLE Saved_Videos (
    saved_video_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    video_id INT NOT NULL FOREIGN KEY REFERENCES Videos(video_id),
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UQ_Saved_Videos_user_video UNIQUE (user_id, video_id)
);

-- 4. Bảng Comments (Hỗ trợ cả bình luận gốc và trả lời bình luận - Reply)
CREATE TABLE Comments (
    comment_id INT IDENTITY(1,1) PRIMARY KEY,
    video_id INT NOT NULL FOREIGN KEY REFERENCES Videos(video_id) ON DELETE CASCADE,
    author_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    parent_comment_id INT NULL FOREIGN KEY REFERENCES Comments(comment_id), -- NULL: Comment gốc | Có ID: Reply
    content NVARCHAR(MAX) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    moderation_status NVARCHAR(20) NOT NULL DEFAULT 'APPROVED' CHECK (moderation_status IN ('APPROVED', 'PENDING', 'HIDDEN')),
    deleted_at DATETIME NULL
);

-- 5. Bảng AI_Analysis (Kết quả phân tích từ AI)
CREATE TABLE AI_Analysis (
    analysis_id INT IDENTITY(1,1) PRIMARY KEY,
    comment_id INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Comments(comment_id) ON DELETE CASCADE,
    predicted_label NVARCHAR(50) NOT NULL, 
    toxic_score FLOAT NOT NULL CHECK (toxic_score BETWEEN 0.0 AND 1.0),
    confidence FLOAT NOT NULL CHECK (confidence BETWEEN 0.0 AND 1.0),
    is_flagged BIT NOT NULL DEFAULT 0,
    analyzed_at DATETIME NOT NULL DEFAULT GETDATE(),
    moderation_decision NVARCHAR(20) NULL,
    account_score_delta INT NOT NULL DEFAULT 0,
    model_version NVARCHAR(100) NULL
);

-- 6. Bảng Risk_Assessments (Điểm rủi ro tài khoản)
CREATE TABLE Risk_Assessments (
    assessment_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Users(user_id) ON DELETE CASCADE,
    risk_score FLOAT NOT NULL DEFAULT 0.0,
    risk_level NVARCHAR(20) NOT NULL DEFAULT 'LOW' CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    total_violations INT NOT NULL DEFAULT 0,
    total_ai_flags INT NOT NULL DEFAULT 0,
    last_evaluated_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 7. Bảng Admin_Users (Tài khoản quản trị viên)
CREATE TABLE Admin_Users (
    admin_id INT IDENTITY(1,1) PRIMARY KEY,
    username NVARCHAR(50) NOT NULL UNIQUE,
    email NVARCHAR(100) NOT NULL UNIQUE,
    password_hash NVARCHAR(255) NOT NULL,
    full_name NVARCHAR(100) NOT NULL,
    role NVARCHAR(20) NOT NULL DEFAULT 'moderator' CHECK (role IN ('super_admin', 'moderator')),
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 8. Bảng Warnings (Cảnh báo chờ Admin duyệt)
CREATE TABLE Warnings (
    warning_id INT IDENTITY(1,1) PRIMARY KEY,
    comment_id INT NOT NULL FOREIGN KEY REFERENCES Comments(comment_id),
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    analysis_id INT NOT NULL FOREIGN KEY REFERENCES AI_Analysis(analysis_id),
    priority NVARCHAR(20) NOT NULL DEFAULT 'MEDIUM' CHECK (priority IN ('LOW', 'MEDIUM', 'HIGH')),
    status NVARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE TABLE User_Notifications (
    notification_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    comment_id INT NULL FOREIGN KEY REFERENCES Comments(comment_id),
    title NVARCHAR(150) NOT NULL,
    message NVARCHAR(MAX) NOT NULL,
    is_read BIT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Points_Ledger (
    ledger_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id) ON DELETE CASCADE,
    points_delta INT NOT NULL CHECK (points_delta <> 0),
    action_type NVARCHAR(30) NOT NULL,
    reference_id INT NOT NULL,
    description NVARCHAR(150) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UQ_Points_Ledger_user_action_ref UNIQUE (user_id, action_type, reference_id)
);

CREATE TABLE Admin_Notifications (
    notification_id INT IDENTITY(1,1) PRIMARY KEY,
    admin_id INT NULL FOREIGN KEY REFERENCES Admin_Users(admin_id),
    warning_id INT NULL FOREIGN KEY REFERENCES Warnings(warning_id),
    title NVARCHAR(150) NOT NULL,
    message NVARCHAR(MAX) NOT NULL,
    is_read BIT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 9. Bảng Violations (Vi phạm đã xác nhận)
CREATE TABLE Violations (
    violation_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    comment_id INT NULL FOREIGN KEY REFERENCES Comments(comment_id),
    violation_type NVARCHAR(50) NOT NULL,
    severity INT NOT NULL CHECK (severity BETWEEN 1 AND 5),
    confirmed_by INT NOT NULL FOREIGN KEY REFERENCES Admin_Users(admin_id),
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 10. Bảng Moderation_Actions (Lịch sử xử lý vi phạm tài khoản)
CREATE TABLE Moderation_Actions (
    action_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
    admin_id INT NOT NULL FOREIGN KEY REFERENCES Admin_Users(admin_id),
    action_type NVARCHAR(30) NOT NULL CHECK (action_type IN ('WARNING', 'RESTRICT_COMMENT', 'BAN_TEMPORARY', 'BAN_PERMANENT', 'UNBAN')),
    reason NVARCHAR(MAX) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 11. Bảng Audit_Logs (Nhật ký quản trị)
CREATE TABLE Audit_Logs (
    log_id INT IDENTITY(1,1) PRIMARY KEY,
    admin_id INT NOT NULL FOREIGN KEY REFERENCES Admin_Users(admin_id),
    action_name NVARCHAR(100) NOT NULL,
    target_entity NVARCHAR(50) NOT NULL,
    target_id INT NOT NULL,
    details NVARCHAR(MAX) NULL,
    timestamp DATETIME NOT NULL DEFAULT GETDATE()
);
GO

-- Indexes used by video comment and moderation dashboard queries.
CREATE INDEX IX_Comments_VideoId ON Comments(video_id);
CREATE INDEX IX_Comments_ParentId ON Comments(parent_comment_id);
CREATE INDEX IX_AI_Analysis_Flagged ON AI_Analysis(is_flagged);
CREATE INDEX IX_Video_Likes_video_id ON Video_Likes(video_id);
CREATE INDEX IX_Saved_Videos_user_id ON Saved_Videos(user_id);
CREATE INDEX IX_User_Notifications_user_read ON User_Notifications(user_id, is_read, created_at DESC);
CREATE INDEX IX_Points_Ledger_user_created ON Points_Ledger(user_id, created_at DESC);
CREATE INDEX IX_Admin_Notifications_admin_read ON Admin_Notifications(admin_id, is_read, created_at DESC);
GO
