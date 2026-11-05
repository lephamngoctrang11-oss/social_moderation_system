USE SocialModerationDB;
GO

-- 1. Tạo tài khoản Admin mặc định (password hash mẫu cho: Admin@123456)
INSERT INTO Admin_Users (username, email, password_hash, full_name, role)
VALUES ('admin_root', 'admin@moderation.vn', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeg6Lruj3vjPGga31lW', N'Quản Trị Viên Hệ Thống', 'super_admin');

-- 2. Tạo User mô phỏng
INSERT INTO Users (username, display_name, status, avatar_url) VALUES
(N'user_nguyen_a', N'Nguyễn Văn A', 'active', 'https://example.com/avatar/1.jpg'),
(N'user_tran_b', N'Trần Thị B', 'active', 'https://example.com/avatar/2.jpg'),
(N'user_troll_99', N'Tài Khoản Spammer', 'active', 'https://example.com/avatar/3.jpg');

-- 3. Tạo Video mô phỏng (Có đầy đủ thumbnail, mô tả, trạng thái duyệt)
INSERT INTO Videos (owner_id, title, description, video_url, thumbnail_url, duration, views_count, likes_count, status) VALUES
(1, N'Hướng dẫn lập trình Python FastAPI cho người mới', N'Cùng học tạo REST API nhanh chóng với FastAPI nhé các bạn!', 'https://example.com/video/python.mp4', 'https://example.com/thumb/python.jpg', 180, 1250, 98, 'active'),
(2, N'Review sản phẩm công nghệ mới nhất', N'Đập hộp siêu phẩm 2026, thiết kế cực đẹp.', 'https://example.com/video/review.mp4', 'https://example.com/thumb/review.jpg', 60, 4500, 320, 'active'),
(3, N'Video chờ kiểm duyệt', N'Video này vừa đăng lên, admin cần duyệt mới được hiện.', 'https://example.com/video/spam.mp4', 'https://example.com/thumb/spam.jpg', 15, 0, 0, 'pending');

-- 4. Tạo Bình luận mô phỏng (Bình thường & Độc hại)
INSERT INTO Comments (video_id, author_id, content) VALUES
(1, 2, N'Video giải thích rất chi tiết và dễ hiểu, cảm ơn tác giả!'),
(1, 3, N'Đồ ngu học, viết code ngu như bò mà cũng đòi làm video hướng dẫn.'),
(2, 1, N'Sản phẩm này nhìn thiết kế đẹp phết.'),
(2, 3, N'Biến đi thằng rác rưởi, nhìn mặt mày là muốn đấm rồi.');
GO