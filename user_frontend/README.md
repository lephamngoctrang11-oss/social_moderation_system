# User Frontend

Flutter app dành cho user, độc lập với `admin_frontend`.

## Tạo platform runner

Nếu chưa có thư mục `web`, `android` hoặc `windows`, chạy trong thư mục này:

```powershell
flutter create --project-name user_frontend --platforms web,android,windows .
flutter pub get
```

## Chạy trên web

```powershell
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Android Emulator cần dùng host `10.0.2.2`:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Trang chủ tải danh sách video công khai từ `GET /api/user/feed` (chỉ video có trạng thái `active`). Video phát từ `video_url`; nếu trường này đang `NULL`, giao diện hiện ảnh `thumbnail_url` và báo đang dùng ảnh bìa. Hồ sơ, tim, lưu, theo dõi, bình luận, hộp thư và thông báo yêu cầu đăng nhập; khách vẫn xem được feed.

Để video phát trên mobile, đảm bảo Android manifest có quyền `INTERNET` và cho phép cleartext HTTP khi đang chạy local. Dùng URL video MP4 có thể truy cập từ thiết bị/emulator; trong Android Emulator, dùng `10.0.2.2` thay cho `127.0.0.1`.

Backend phải đang chạy và đã áp dụng `backend/migrations/001_user_email_auth.sql`.
