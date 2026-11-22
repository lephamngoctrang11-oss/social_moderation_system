# Cài đặt đăng ký và đăng nhập User

## 1. Cập nhật SQL Server

Mở SQL Server Management Studio và chạy lần lượt các script:

```text
backend/migrations/001_user_email_auth.sql
backend/migrations/002_schema_alignment.sql
backend/migrations/003_video_interactions_ai_moderation.sql
backend/migrations/004_points_rewards_and_review.sql
backend/migrations/005_social_follow_views_messages.sql
```

Script bổ sung tài khoản email/OTP, điểm tài khoản, bảng thích/lưu video, trạng thái kiểm duyệt/xóa mềm của comment, thông báo user/admin, theo dõi tài khoản, lượt xem và tin nhắn.

## 2. Cấu hình email

Thêm các dòng sau vào `backend/.env`, thay bằng thông tin SMTP thật. Với Gmail, tạo App Password và dùng mật khẩu đó thay vì mật khẩu Gmail thường.

```dotenv
SECRET_KEY=<chuỗi-ngẫu-nhiên-dài-riêng>
OTP_PEPPER=<chuỗi-ngẫu-nhiên-khác>
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-email@gmail.com
SMTP_PASSWORD=your-app-password
SMTP_FROM=your-email@gmail.com
SMTP_USE_SSL=false
```

Không commit file `backend/.env` lên Git.

## 3. Cài dependency và chạy backend

Từ thư mục gốc dự án:

```powershell
.\venv\Scripts\python.exe -m pip install python-dotenv email-validator
.\venv\Scripts\python.exe -m uvicorn backend.app.main:app --reload --host 0.0.0.0 --port 8000
```

Avatar mặc định được phục vụ tại `/uploads/avatars/avata1.jpg`.

## 4. Tạo platform Flutter và chạy app user

Trong PowerShell:

```powershell
cd .\user_frontend
flutter create --project-name user_frontend --platforms web,android,windows .
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Với Android Emulator, dùng `http://10.0.2.2:8000` làm `API_BASE_URL`.

Các endpoint: `POST /api/user/auth/register`, `POST /api/user/auth/verify-otp`, `POST /api/user/auth/login`.

## 5. API tương tác và kiểm duyệt comment

Các thao tác ghi yêu cầu `Authorization: Bearer <access_token>`:

- `POST/DELETE /api/user/videos/{video_id}/like`: thích/bỏ thích.
- `POST/DELETE /api/user/videos/{video_id}/save`: lưu/bỏ lưu.
- `GET /api/user/me/interactions`: đồng bộ trạng thái đã thích/đã lưu.
- `GET /api/user/me/videos?collection=liked|saved`: danh sách video yêu thích/đã lưu.
- `POST /api/comments/`: tạo bình luận hoặc trả lời; AI phân tích đồng bộ trước khi API trả kết quả.
- `POST /api/comments/{comment_id}/publish-after-warning`: user xác nhận tiếp tục công khai bình luận bị AI cảnh báo; không phân tích hoặc trừ điểm lần hai.
- `DELETE /api/user/comments/{comment_id}`: chủ bình luận xóa mềm bình luận của mình.
- `GET /api/user/videos/{video_id}/comments`: đọc các bình luận đã được duyệt, công khai.
- `GET /api/user/me/notifications`: thông báo kết quả kiểm duyệt cho user.
- `GET /api/user/me/points`: điểm hiện tại, nhiệm vụ và lịch sử cộng/trừ điểm.
- `GET /api/user/me/flagged-comments`: xem lại bình luận bị AI gắn cờ; xóa bình luận không hoàn lại điểm.
- `GET /api/admin/notifications?unread_only=true`: cảnh báo AI cho admin; `POST /api/admin/notifications/{id}/read` đánh dấu đã đọc.

Mô hình được nạp từ `ai_models/saved_models/baseline_model.pkl` và `tfidf_vectorizer.pkl`. Thích video lần đầu được +5 điểm, bình luận tốt được AI duyệt được +10 điểm (tài khoản tối đa 1000 điểm); bỏ thích rồi thích lại cùng video không nhận thưởng lần nữa. Bình luận bị gắn cờ bị trừ điểm và gửi thông báo user/admin kèm số điểm còn lại; bình luận bình thường không tạo thông báo. User xem/xóa bình luận bị gắn cờ trong mục “Điểm & bình luận bị cảnh báo”; xóa không hoàn điểm. Bình luận bị gắn cờ ban đầu được giữ ẩn để user chọn có tiếp tục công khai không. Trạng thái `warned` vẫn được phép bình luận tiếp. Quy tắc hiện tại chỉ tự đưa tài khoản vào danh sách đen khi AI dự đoán hate speech với toxic score từ 0.95 và confidence từ 0.75, có ít nhất 3 cờ độc hại với toxic score từ 0.85, hoặc điểm tài khoản về 0. Các ngưỡng nằm trong `backend/app/services/comment_moderation_service.py` để nhóm điều chỉnh sau khi đánh giá false positive.


