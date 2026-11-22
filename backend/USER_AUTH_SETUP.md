# Cài đặt đăng ký và đăng nhập User

## 1. Cập nhật SQL Server

Mở SQL Server Management Studio và chạy lần lượt hai script:

```text
backend/migrations/001_user_email_auth.sql
backend/migrations/002_schema_alignment.sql
```

Script thêm email, password hash, trạng thái xác minh và bảng lưu OTP đang chờ vào database hiện tại.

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
