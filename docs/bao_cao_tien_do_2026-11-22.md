# Báo cáo tiến độ đồ án tốt nghiệp

**Ngày báo cáo:** 22/11/2026

**Đề tài:** Xây dựng hệ thống quản trị và hỗ trợ kiểm duyệt bình luận độc hại trên nền tảng mạng xã hội mô phỏng bằng trí tuệ nhân tạo

**GVHD:** TS. Đặng Văn Thìn
**Thành viên:** Lê Phạm Ngọc Trang và Nguyễn Thị Thùy Trang

## 1. Công việc đã hoàn thành

### Backend, API và cơ sở dữ liệu

- Bổ sung luồng đăng ký tài khoản bằng email, xác minh OTP và đăng nhập; mật khẩu được lưu dưới dạng hash. OTP chờ xác minh được lưu dạng hash và có thời hạn.
- Cập nhật mô hình dữ liệu và SQL Server schema cho email, trạng thái xác minh email, mật khẩu hash, avatar mặc định và quan hệ đánh giá rủi ro; chuẩn bị các migration để đồng bộ cơ sở dữ liệu hiện có.
- Bổ sung hướng dẫn cấu hình SMTP và chạy backend; thông tin SMTP thật được cấu hình riêng trong `.env`.
- Bổ sung API feed công khai đọc video đang hoạt động từ bảng `Videos`, API tìm kiếm công khai video/người dùng và API đọc bình luận theo video.

### Giao diện Flutter

- Hoàn thiện luồng đăng ký, OTP, đăng nhập và đăng xuất cho app người dùng.
- Bổ sung giao diện feed web/mobile lấy dữ liệu video từ API, hiển thị người đăng, mô tả và số liệu tương tác; hỗ trợ URL video và ảnh bìa tùy chọn.
- Cho phép khách xem feed, tìm kiếm video/người dùng và đọc bình luận. Các thao tác thả tim, đăng bình luận, theo dõi và xem hồ sơ vẫn yêu cầu đăng nhập.
- Bổ sung điều khiển phát/tạm dừng video khi chạm và thao tác nháy đúp để thả tim.

## 2. Kết quả trong ngày

Đã mở rộng quy trình từ đăng ký/xác minh tài khoản đến xem nội dung mô phỏng qua API. Các API mới dùng dữ liệu SQL Server hiện có, không cần tạo một bảng video feed riêng. Hướng dẫn cài đặt và migration được lưu cùng mã nguồn để thuận tiện tái tạo môi trường.

## 3. Nội dung còn tiếp tục

- Chưa nối việc lưu lượt thích và gửi bình luận từ app vào cơ sở dữ liệu; phần tương tác phía giao diện hiện chưa thay thế API ghi dữ liệu có xác thực.
- Chưa kiểm thử hồi quy toàn luồng sau các cập nhật hôm nay.
- Tiếp tục kiểm thử phân quyền API, luồng duyệt cảnh báo, ghi nhật ký quản trị và quy trình tích hợp AI.
- Hoàn thiện thực nghiệm mô hình bằng Precision, Recall, F1-score và confusion matrix theo đề cương.

## 4. Lưu ý về phạm vi đề tài

Đề cương tập trung vào backend, API, dữ liệu, AI và giao diện quản trị; không yêu cầu giao diện mạng xã hội hoặc phát video cho người dùng cuối. Feed Flutter người dùng đang là phần mở rộng để mô phỏng nền tảng và kiểm tra dữ liệu video/bình luận. Nhóm nên trao đổi với GVHD trước khi xác định đây là sản phẩm bàn giao chính thức.

## 5. Kế hoạch tiếp theo

1. Xây dựng API tương tác có xác thực để lưu lượt thích và bình luận an toàn.
2. Kiểm thử tích hợp đăng ký OTP, feed, tìm kiếm, bình luận và các API quản trị.
3. Hoàn thành đánh giá mô hình AI và ghi lại kết quả thực nghiệm.
4. Xác nhận phạm vi app người dùng với GVHD, sau đó cập nhật báo cáo và kịch bản demo.
