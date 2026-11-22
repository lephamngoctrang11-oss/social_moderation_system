import 'package:dio/dio.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

class AuthApi {
  AuthApi()
    : _dio = Dio(
        BaseOptions(
          baseUrl: '$apiBaseUrl/api/user/auth',
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
          headers: {'Content-Type': 'application/json'},
        ),
      );

  final Dio _dio;

  Future<Map<String, dynamic>> register({
    required String email,
    required String username,
    required String displayName,
    required String password,
  }) async {
    final response = await _dio.post(
      '/register',
      data: {
        'email': email,
        'username': username,
        'display_name': displayName,
        'password': password,
      },
    );
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String code,
  }) async {
    final response = await _dio.post(
      '/verify-otp',
      data: {'email': email, 'code': code},
    );
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      '/login',
      data: {'email': email, 'password': password},
    );
    return Map<String, dynamic>.from(response.data);
  }

  String errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
      if (error.response == null) {
        return 'Không kết nối được máy chủ. Hãy kiểm tra backend và địa chỉ API.';
      }
    }
    return 'Có lỗi xảy ra. Vui lòng thử lại.';
  }
}
