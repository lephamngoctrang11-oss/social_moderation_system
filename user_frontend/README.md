# User Frontend

Flutter app dành cho user, độc lập với `admin_frontend`.

## Tạo platform runner

Nếu chưa có thư mục `web`, `android` hoặc `windows`, chạy trong thư mục này:

```powershell
flutter create --project-name user_frontend --platforms web,android,windows .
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

Backend phải đang chạy và đã áp dụng `backend/migrations/001_user_email_auth.sql`.
