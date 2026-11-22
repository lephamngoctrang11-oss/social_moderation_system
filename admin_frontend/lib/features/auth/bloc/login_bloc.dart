import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'login_event.dart';
import 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  // Địa chỉ API FastAPI Backend
  final String baseUrl = "http://127.0.0.1:8000/api/auth";

  LoginBloc() : super(LoginInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(LoginLoading());
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "username": event.username,
          "password": event.password,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        emit(
          LoginSuccess(
            message: data['message'],
            adminId: data['admin_id'],
            username: data['username'], // Lấy username từ API
            role: data['role'],
          ),
        );
      } else {
        // Bắt lỗi 401 Unauthorized từ FastAPI (ví dụ: "Sai tên đăng nhập hoặc mật khẩu.")
        final errorData = json.decode(response.body);
        emit(LoginFailure(errorData['detail'] ?? "Đăng nhập thất bại"));
      }
    } catch (e) {
      emit(LoginFailure("Không thể kết nối đến Backend: $e"));
    }
  }
}
