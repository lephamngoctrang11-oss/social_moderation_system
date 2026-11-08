USE SocialModerationDB;
GO

-- 1. Nạp Admin & Người dùng mẫu
INSERT INTO Admin_Users (username, email, password_hash, full_name, role) VALUES
(N'admin_trang', N'trang.admin@system.com', N'hashed_pw_123', N'Lê Trang Admin', N'super_admin');

INSERT INTO Users (username, display_name, status) VALUES
(N'user_van_a', N'Nguyễn Văn A', N'active'),
(N'user_toxic_b', N'Trần Văn B (Toxic)', N'warned'),
(N'user_hater_c', N'Phạm Văn C (Hater)', N'restricted');

-- 2. Nạp Video mẫu
INSERT INTO Videos (owner_id, title, description, video_url) VALUES
(1, N'Hướng dẫn lập trình FastAPI', N'Video hướng dẫn backend với Python', N'https://cdn.example.com/v1.mp4');

-- 3. Nạp Bình luận Gốc & Bình luận Reply
INSERT INTO Comments (video_id, author_id, parent_comment_id, content) VALUES
(1, 1, NULL, N'Video hướng dẫn rất chi tiết và dễ hiểu, cảm ơn anh!'), -- Comment_ID = 1 (Gốc)
(1, 2, 1, N'Nói xàm vãi, viết code ngu như bò mà cũng đòi làm clip'),     -- Comment_ID = 2 (Reply cho Comment 1)
(1, 3, 1, N'Mày mà ra đường tao cho ăn đạn nghe chưa');                 -- Comment_ID = 3 (Reply cho Comment 1)

-- 4. Nạp Kết quả Phân tích AI
INSERT INTO AI_Analysis (comment_id, predicted_label, toxic_score, confidence, is_flagged) VALUES
(1, N'CLEAN', 0.01, 0.99, 0),
(2, N'INSULT', 0.89, 0.94, 1),
(3, N'HATE_SPEECH', 0.97, 0.99, 1);

-- 5. Nạp Đánh giá rủi ro tài khoản
INSERT INTO Risk_Assessments (user_id, risk_score, risk_level, total_violations) VALUES
(1, 0.0, N'LOW', 0),
(2, 65.0, N'HIGH', 1),
(3, 95.0, N'CRITICAL', 3);

-- 6. Nạp Cảnh báo chờ xử lý
INSERT INTO Warnings (comment_id, user_id, analysis_id, priority, status) VALUES
(2, 2, 2, N'MEDIUM', N'PENDING'),
(3, 3, 3, N'HIGH', N'PENDING');
GO