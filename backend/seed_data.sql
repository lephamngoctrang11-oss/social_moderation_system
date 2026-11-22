
USE SocialModerationDB;
GO

-- =============================================
-- 1. USERS: 15 tài khoản
-- =============================================
INSERT INTO Users (username, display_name, avatar_url, status)
VALUES
('nguyenan01', N'Nguyễn Văn An', 'http://127.0.0.1:8000/uploads/avatars/avata1.jpg', 'active'),
('tranbinh02', N'Trần Thị Bình', 'http://127.0.0.1:8000/uploads/avatars/avata2.jpg', 'active'),
('lecuong03', N'Lê Minh Cường', 'http://127.0.0.1:8000/uploads/avatars/avata3.jpg', 'warned'),
('phamduy04', N'Phạm Quốc Duy', 'http://127.0.0.1:8000/uploads/avatars/avata1.jpg', 'active'),
('hoangha05', N'Hoàng Ngọc Hà', 'http://127.0.0.1:8000/uploads/avatars/avata2.jpg', 'restricted'),
('vuminh06', N'Vũ Đức Minh', 'http://127.0.0.1:8000/uploads/avatars/avata3.jpg', 'active'),
('danglinh07', N'Đặng Mỹ Linh', 'http://127.0.0.1:8000/uploads/avatars/avata1.jpg', 'active'),
('buituan08', N'Bùi Anh Tuấn', 'http://127.0.0.1:8000/uploads/avatars/avata2.jpg', 'banned'),
('dothao09', N'Đỗ Phương Thảo', 'http://127.0.0.1:8000/uploads/avatars/avata3.jpg', 'active'),
('ngocnam10', N'Ngô Hoàng Nam', 'http://127.0.0.1:8000/uploads/avatars/avata1.jpg', 'warned'),
('lyvy11', N'Lý Khánh Vy', 'http://127.0.0.1:8000/uploads/avatars/avata2.jpg', 'active'),
('phanlong12', N'Phan Thành Long', 'http://127.0.0.1:8000/uploads/avatars/avata3.jpg', 'active'),
('maianh13', N'Mai Ngọc Anh', 'http://127.0.0.1:8000/uploads/avatars/avata1.jpg', 'restricted'),
('trungkien14', N'Nguyễn Trung Kiên', 'http://127.0.0.1:8000/uploads/avatars/avata2.jpg', 'active'),
('thuyduong15', N'Phạm Thùy Dương', 'http://127.0.0.1:8000/uploads/avatars/avata3.jpg', 'active');
GO

-- =============================================
-- 2. VIDEOS: 12 video
-- =============================================
INSERT INTO Videos
(owner_id, title, description, video_url, thumbnail_url,
 duration, views_count, likes_count, status)
VALUES
(1, N'Một ngày của tôi', N'Chia sẻ cuộc sống hằng ngày', NULL, 'http://127.0.0.1:8000/uploads/videos/video1.jpg', 60, 1200, 150, 'active'),
(2, N'Khám phá Sài Gòn', N'Những địa điểm thú vị tại Sài Gòn', NULL, 'http://127.0.0.1:8000/uploads/videos/video2.jpg', 90, 2500, 320, 'active'),
(3, N'Chia sẻ kiến thức IT', N'Một số kiến thức công nghệ cơ bản', NULL, 'http://127.0.0.1:8000/uploads/videos/video1.jpg', 120, 800, 80, 'flagged'),
(4, N'Ẩm thực đường phố', N'Các món ăn đường phố hấp dẫn', NULL, 'http://127.0.0.1:8000/uploads/videos/video2.jpg', 45, 5000, 600, 'active'),
(5, N'Kinh nghiệm học tập', N'Phương pháp học tập hiệu quả', NULL, 'http://127.0.0.1:8000/uploads/videos/video1.jpg', 75, 1500, 200, 'active'),
(6, N'Chuyến du lịch Đà Lạt', N'Khám phá thành phố ngàn hoa', NULL, 'http://127.0.0.1:8000/uploads/videos/video2.jpg', 100, 3200, 410, 'active'),
(7, N'Mẹo sử dụng Excel', N'Những thủ thuật Excel hữu ích', NULL, 'http://127.0.0.1:8000/uploads/videos/video1.jpg', 55, 1800, 250, 'active'),
(8, N'Video gây tranh cãi', N'Nội dung có nhiều phản hồi tiêu cực', NULL, 'http://127.0.0.1:8000/uploads/videos/video2.jpg', 80, 9000, 300, 'flagged'),
(9, N'Chăm sóc thú cưng', N'Chia sẻ cách chăm sóc chó mèo', NULL, 'http://127.0.0.1:8000/uploads/videos/video1.jpg', 65, 2100, 350, 'active'),
(10, N'Tin tức công nghệ', N'Cập nhật xu hướng công nghệ', NULL, 'http://127.0.0.1:8000/uploads/videos/video2.jpg', 110, 4000, 500, 'active'),
(11, N'Bí quyết sống khỏe', N'Một số thói quen tích cực', NULL, 'http://127.0.0.1:8000/uploads/videos/video1.jpg', 70, 1700, 220, 'pending'),
(12, N'Chia sẻ kinh nghiệm', N'Góc nhìn cá nhân về cuộc sống', NULL, 'http://127.0.0.1:8000/uploads/videos/video2.jpg', 95, 2800, 300, 'active');
GO

-- =============================================
-- 3. COMMENTS: 20 bình luận
-- =============================================
INSERT INTO Comments (video_id, author_id, parent_comment_id, content)
VALUES
(1, 2, NULL, N'Video rất hay, cảm ơn bạn đã chia sẻ!'),
(1, 3, NULL, N'Nội dung thật vô nghĩa.'),
(2, 4, NULL, N'Sài Gòn đẹp quá!'),
(2, 5, NULL, N'Mình rất thích địa điểm này.'),
(3, 8, NULL, N'Bạn thật ngu ngốc, đừng đăng nữa!'),
(3, 1, NULL, N'Mình nghĩ nội dung này khá hữu ích.'),
(4, 6, NULL, N'Món ăn nhìn hấp dẫn quá.'),
(4, 7, NULL, N'Chia sẻ địa chỉ quán đi bạn.'),
(5, 9, NULL, N'Cảm ơn vì những kinh nghiệm bổ ích.'),
(5, 10, NULL, N'Bài viết quá tệ, chẳng có ích gì.'),
(6, 11, NULL, N'Đà Lạt đẹp thật sự!'),
(7, 12, NULL, N'Mẹo Excel rất hữu ích.'),
(8, 8, NULL, N'Tôi sẽ tìm bạn để giải quyết chuyện này!'),
(8, 13, NULL, N'Mình không đồng ý với quan điểm này.'),
(9, 14, NULL, N'Chú chó dễ thương quá.'),
(10, 15, NULL, N'Thông tin công nghệ rất cập nhật.'),
(1, 5, 1, N'Cảm ơn bạn, mình cũng thấy vậy.'),
(3, 4, 5, N'Mọi người nên bình luận lịch sự nhé.'),
(8, 2, 13, N'Mong mọi người giữ bình tĩnh.'),
(10, 3, 16, N'Bạn có thể chia sẻ thêm nguồn không?');
GO

-- =============================================
-- 4. AI_ANALYSIS: 20 kết quả AI
-- =============================================
INSERT INTO AI_Analysis
(comment_id, predicted_label, toxic_score, confidence, is_flagged)
VALUES
(1, 'NON_TOXIC', 0.02, 0.98, 0),
(2, 'TOXIC', 0.85, 0.93, 1),
(3, 'NON_TOXIC', 0.01, 0.99, 0),
(4, 'NON_TOXIC', 0.03, 0.97, 0),
(5, 'TOXIC', 0.96, 0.98, 1),
(6, 'NON_TOXIC', 0.05, 0.95, 0),
(7, 'NON_TOXIC', 0.02, 0.99, 0),
(8, 'NON_TOXIC', 0.01, 0.96, 0),
(9, 'NON_TOXIC', 0.02, 0.98, 0),
(10, 'TOXIC', 0.78, 0.91, 1),
(11, 'NON_TOXIC', 0.01, 0.99, 0),
(12, 'NON_TOXIC', 0.04, 0.97, 0),
(13, 'THREAT', 0.99, 0.99, 1),
(14, 'NON_TOXIC', 0.25, 0.85, 0),
(15, 'NON_TOXIC', 0.01, 0.98, 0),
(16, 'NON_TOXIC', 0.02, 0.99, 0),
(17, 'NON_TOXIC', 0.01, 0.97, 0),
(18, 'NON_TOXIC', 0.08, 0.90, 0),
(19, 'NON_TOXIC', 0.05, 0.92, 0),
(20, 'NON_TOXIC', 0.03, 0.96, 0);
GO

-- =============================================
-- 5. RISK_ASSESSMENTS: 15 tài khoản
-- =============================================
INSERT INTO Risk_Assessments
(user_id, risk_score, risk_level, total_violations)
VALUES
(1, 0.05, 'LOW', 0),
(2, 0.10, 'LOW', 0),
(3, 0.65, 'MEDIUM', 1),
(4, 0.02, 'LOW', 0),
(5, 0.75, 'HIGH', 2),
(6, 0.08, 'LOW', 0),
(7, 0.12, 'LOW', 0),
(8, 0.98, 'CRITICAL', 5),
(9, 0.04, 'LOW', 0),
(10, 0.60, 'MEDIUM', 1),
(11, 0.03, 'LOW', 0),
(12, 0.07, 'LOW', 0),
(13, 0.82, 'HIGH', 3),
(14, 0.02, 'LOW', 0),
(15, 0.05, 'LOW', 0);
GO

-- =============================================
-- 6. ADMIN_USERS: 10 quản trị viên
-- =============================================
INSERT INTO Admin_Users
(username, email, password_hash, full_name, role)
VALUES
('admin01', 'admin01@example.com', 'HASH_DEMO_01', N'Nguyễn Hoàng Admin', 'super_admin'),
('admin02', 'admin02@example.com', 'HASH_DEMO_02', N'Trần Minh Moderator', 'moderator'),
('admin03', 'admin03@example.com', 'HASH_DEMO_03', N'Lê Thanh Admin', 'moderator'),
('admin04', 'admin04@example.com', 'HASH_DEMO_04', N'Phạm Quốc Bảo', 'moderator'),
('admin05', 'admin05@example.com', 'HASH_DEMO_05', N'Đỗ Ngọc Mai', 'moderator'),
('admin06', 'admin06@example.com', 'HASH_DEMO_06', N'Vũ Đức Long', 'moderator'),
('admin07', 'admin07@example.com', 'HASH_DEMO_07', N'Hoàng Minh Tú', 'moderator'),
('admin08', 'admin08@example.com', 'HASH_DEMO_08', N'Bùi Khánh Linh', 'moderator'),
('admin09', 'admin09@example.com', 'HASH_DEMO_09', N'Ngô Anh Khoa', 'moderator'),
('admin10', 'admin10@example.com', 'HASH_DEMO_10', N'Mai Phương Thảo', 'moderator');
GO

-- =============================================
-- 7. WARNINGS: 15 cảnh báo
-- =============================================
INSERT INTO Warnings
(comment_id, user_id, analysis_id, priority, status)
VALUES
(2, 3, 2, 'HIGH', 'PENDING'),
(5, 8, 5, 'HIGH', 'APPROVED'),
(10, 10, 10, 'MEDIUM', 'PENDING'),
(13, 8, 13, 'HIGH', 'PENDING'),
(1, 2, 1, 'LOW', 'REJECTED'),
(3, 4, 3, 'LOW', 'REJECTED'),
(4, 5, 4, 'LOW', 'REJECTED'),
(6, 1, 6, 'LOW', 'REJECTED'),
(7, 6, 7, 'LOW', 'REJECTED'),
(8, 7, 8, 'LOW', 'REJECTED'),
(9, 9, 9, 'LOW', 'REJECTED'),
(11, 11, 11, 'LOW', 'REJECTED'),
(12, 12, 12, 'LOW', 'REJECTED'),
(14, 13, 14, 'MEDIUM', 'PENDING'),
(18, 4, 18, 'LOW', 'REJECTED');
GO

-- =============================================
-- 8. VIOLATIONS: 10 vi phạm
-- =============================================
INSERT INTO Violations
(user_id, comment_id, violation_type, severity, confirmed_by)
VALUES
(3, 2, N'INSULT', 3, 1),
(8, 5, N'ABUSIVE_LANGUAGE', 5, 1),
(10, 10, N'OFFENSIVE_LANGUAGE', 3, 2),
(8, 13, N'THREAT', 5, 1),
(5, 14, N'HARASSMENT', 2, 3),
(3, 18, N'INSULT', 2, 2),
(8, NULL, N'REPEATED_VIOLATION', 5, 1),
(10, NULL, N'OFFENSIVE_LANGUAGE', 2, 4),
(13, NULL, N'HARASSMENT', 4, 5),
(5, NULL, N'REPEATED_VIOLATION', 3, 2);
GO

-- =============================================
-- 9. MODERATION_ACTIONS: 15 hành động
-- =============================================
INSERT INTO Moderation_Actions
(user_id, admin_id, action_type, reason)
VALUES
(3, 1, 'WARNING', N'Cảnh báo do sử dụng ngôn từ xúc phạm.'),
(8, 1, 'BAN_PERMANENT', N'Tài khoản có hành vi đe dọa nghiêm trọng.'),
(10, 2, 'WARNING', N'Bình luận có nội dung xúc phạm.'),
(5, 3, 'RESTRICT_COMMENT', N'Tái phạm quy định cộng đồng.'),
(8, 1, 'BAN_TEMPORARY', N'Tạm khóa để xác minh vi phạm.'),
(3, 2, 'WARNING', N'Tiếp tục sử dụng ngôn từ không phù hợp.'),
(13, 5, 'RESTRICT_COMMENT', N'Hành vi quấy rối người dùng khác.'),
(5, 3, 'WARNING', N'Cảnh báo lần đầu.'),
(8, 1, 'BAN_PERMANENT', N'Vi phạm nhiều lần.'),
(10, 4, 'WARNING', N'Ngôn ngữ thiếu văn minh.'),
(3, 2, 'UNBAN', N'Khôi phục quyền truy cập sau khi xem xét.'),
(5, 3, 'RESTRICT_COMMENT', N'Tiếp tục hạn chế bình luận.'),
(13, 5, 'WARNING', N'Cảnh báo về hành vi quấy rối.'),
(8, 1, 'BAN_PERMANENT', N'Duy trì khóa tài khoản.'),
(10, 4, 'RESTRICT_COMMENT', N'Hạn chế bình luận có thời hạn.');
GO

-- =============================================
-- 10. AUDIT_LOGS: 15 nhật ký quản trị
-- =============================================
INSERT INTO Audit_Logs
(admin_id, action_name, target_entity, target_id, details)
VALUES
(1, 'APPROVE_WARNING', 'Warnings', 2, N'Duyệt cảnh báo bình luận số 5.'),
(1, 'BAN_USER', 'Users', 8, N'Khóa tài khoản do vi phạm nghiêm trọng.'),
(2, 'WARN_USER', 'Users', 3, N'Gửi cảnh báo đến người dùng.'),
(3, 'RESTRICT_USER', 'Users', 5, N'Hạn chế quyền bình luận.'),
(1, 'REJECT_WARNING', 'Warnings', 5, N'Từ chối cảnh báo không hợp lệ.'),
(2, 'REVIEW_COMMENT', 'Comments', 10, N'Kiểm tra bình luận bị AI đánh dấu.'),
(4, 'WARN_USER', 'Users', 10, N'Cảnh báo ngôn từ xúc phạm.'),
(5, 'RESTRICT_USER', 'Users', 13, N'Hạn chế tài khoản.'),
(1, 'DELETE_WARNING', 'Warnings', 3, N'Xử lý cảnh báo.'),
(2, 'REVIEW_VIDEO', 'Videos', 8, N'Kiểm tra video bị báo cáo.'),
(3, 'UNBAN_USER', 'Users', 3, N'Khôi phục quyền tài khoản.'),
(4, 'REVIEW_COMMENT', 'Comments', 13, N'Xem xét bình luận có nội dung đe dọa.'),
(5, 'APPROVE_WARNING', 'Warnings', 4, N'Xác nhận cảnh báo.'),
(1, 'BAN_USER', 'Users', 8, N'Duy trì khóa tài khoản.'),
(2, 'UPDATE_RISK', 'Risk_Assessments', 8, N'Cập nhật điểm rủi ro.');
GO

PRINT N'Đã thêm dữ liệu mẫu thành công!';
GO

-- Bước 1: Tự động quét và xóa toàn bộ các ràng buộc Foreign Key trong Database
DECLARE @Sql NVARCHAR(MAX) = N'';
SELECT @Sql += N'ALTER TABLE ' + QUOTENAME(OBJECT_SCHEMA_NAME(parent_object_id)) + '.' + QUOTENAME(OBJECT_NAME(parent_object_id)) + 
               N' DROP CONSTRAINT ' + QUOTENAME(name) + N';'
FROM sys.foreign_keys;
EXEC sp_executesql @Sql;

-- Bước 2: Sau khi đã gỡ hết khóa ngoại, thoải mái xóa sạch toàn bộ các bảng
EXEC sp_MSforeachtable 'DROP TABLE ?';