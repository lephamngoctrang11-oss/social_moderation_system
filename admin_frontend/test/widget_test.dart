import 'package:flutter_test/flutter_test.dart';
import 'package:admin_frontend/main.dart';

void main() {
  testWidgets('Smoke test ứng dụng Quản trị Kiểm duyệt', (
    WidgetTester tester,
  ) async {
    // 1. Khởi chạy ứng dụng ModerationAdminApp
    await tester.pumpWidget(const AdminApp());

    // 2. Kiểm tra xem Tiêu đề ứng dụng Admin có hiển thị trên màn hình không
    expect(
      find.text('HỆ THỐNG QUẢN TRỊ & KIỂM DUYỆT BÌNH LUẬN (AI)'),
      findsOneWidget,
    );
  });
}
