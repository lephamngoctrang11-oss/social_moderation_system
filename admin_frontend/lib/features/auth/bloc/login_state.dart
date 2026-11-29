abstract class LoginState {}

class LoginInitial extends LoginState {}

class LoginLoading extends LoginState {}

class LoginSuccess extends LoginState {
  final String message;
  final int adminId;
  final String username; // Thêm username
  final String role;
  final String accessToken;

  LoginSuccess({
    required this.message,
    required this.adminId,
    required this.username,
    required this.role,
    required this.accessToken,
  });
}

class LoginFailure extends LoginState {
  final String error;
  LoginFailure(this.error);
}
