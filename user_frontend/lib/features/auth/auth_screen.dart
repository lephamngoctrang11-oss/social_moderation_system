import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/auth_api.dart';

enum AuthMode { login, register, verify, signedIn }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _api = AuthApi();
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();

  AuthMode _mode = AuthMode.login;
  bool _busy = false;
  bool _hidePassword = true;
  String _message = '';
  Map<String, dynamic>? _user;

  @override
  void dispose() {
    _email.dispose();
    _username.dispose();
    _displayName.dispose();
    _password.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      await action();
    } on DioException catch (error) {
      setState(() => _message = _api.errorMessage(error));
    } catch (error) {
      setState(() => _message = _api.errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _register() => _run(() async {
    if (!_formKey.currentState!.validate()) return;
    await _api.register(
      email: _email.text.trim(),
      username: _username.text.trim(),
      displayName: _displayName.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() {
      _mode = AuthMode.verify;
      _message = 'Đã gửi mã xác nhận đến ${_email.text.trim()}';
    });
  });

  Future<void> _verify() => _run(() async {
    if (!_formKey.currentState!.validate()) return;
    final result = await _api.verifyOtp(
      email: _email.text.trim(),
      code: _otp.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _user = Map<String, dynamic>.from(result['user'] as Map);
      _mode = AuthMode.signedIn;
      _message = 'Tài khoản đã được xác minh thành công.';
    });
  });

  Future<void> _login() => _run(() async {
    if (!_formKey.currentState!.validate()) return;
    final result = await _api.login(
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() {
      _user = Map<String, dynamic>.from(result['user'] as Map);
      _mode = AuthMode.signedIn;
      _message = 'Đăng nhập thành công.';
    });
  });

  @override
  Widget build(BuildContext context) {
    if (_mode == AuthMode.signedIn) return _profile();

    final isRegister = _mode == AuthMode.register;
    final isVerify = _mode == AuthMode.verify;
    final title = isVerify
        ? 'Xác nhận email'
        : isRegister
        ? 'Tạo tài khoản'
        : 'Chào mừng trở lại';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Color(0xFFE8EAF1)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const CircleAvatar(
                          radius: 27,
                          backgroundColor: Color(0xFFEEF2FF),
                          child: Icon(Icons.forum_rounded, color: Color(0xFF4F46E5)),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isVerify
                              ? 'Nhập mã 6 chữ số chúng tôi đã gửi đến email của bạn.'
                              : 'Tham gia cộng đồng với trải nghiệm an toàn hơn.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF667085)),
                        ),
                        const SizedBox(height: 26),
                        if (!isVerify) ...[
                          if (isRegister) ...[
                            _field(_displayName, 'Tên hiển thị', Icons.badge_outlined),
                            const SizedBox(height: 14),
                            _field(
                              _username,
                              'Tên đăng nhập',
                              Icons.alternate_email_rounded,
                              validator: (value) => value == null || value.trim().length < 3
                                  ? 'Tên đăng nhập cần ít nhất 3 ký tự.'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          _field(
                            _email,
                            'Email',
                            Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) => value == null ||
                                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())
                                ? 'Nhập địa chỉ email hợp lệ.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            obscureText: _hidePassword,
                            validator: (value) => value == null ||
                                    (isRegister && value.length < 8) || value.isEmpty
                                ? (isRegister ? 'Mật khẩu cần ít nhất 8 ký tự.' : 'Nhập mật khẩu.')
                                : null,
                            decoration: InputDecoration(
                              labelText: 'Mật khẩu',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                icon: Icon(_hidePassword ? Icons.visibility_off : Icons.visibility),
                              ),
                            ),
                          ),
                        ] else ...[
                          TextFormField(
                            readOnly: true,
                            initialValue: _email.text.trim(),
                            decoration: const InputDecoration(
                              labelText: 'Email nhận mã',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _field(
                            _otp,
                            'Mã OTP 6 chữ số',
                            Icons.verified_user_outlined,
                            keyboardType: TextInputType.number,
                            validator: (value) => value == null || !RegExp(r'^\d{6}$').hasMatch(value.trim())
                                ? 'Mã OTP phải gồm 6 chữ số.'
                                : null,
                          ),
                        ],
                        if (_message.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            _message,
                            style: TextStyle(
                              color: _message.startsWith('Đã gửi') || _message.contains('thành công')
                                  ? const Color(0xFF067647)
                                  : const Color(0xFFB42318),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _busy ? null : (isVerify ? _verify : isRegister ? _register : _login),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            backgroundColor: const Color(0xFF4F46E5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: _busy
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(isVerify ? 'XÁC NHẬN EMAIL' : isRegister ? 'GỬI MÃ OTP' : 'ĐĂNG NHẬP'),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _message = '';
                                  if (isVerify) {
                                    _mode = AuthMode.register;
                                  } else {
                                    _mode = isRegister ? AuthMode.login : AuthMode.register;
                                  }
                                }),
                          child: Text(
                            isVerify
                                ? 'Quay lại đăng ký'
                                : isRegister
                                ? 'Đã có tài khoản? Đăng nhập'
                                : 'Chưa có tài khoản? Đăng ký',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Widget _profile() {
    final user = _user ?? {};
    final avatar = user['avatar_url'] as String?;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Social Moderation'),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() {
              _mode = AuthMode.login;
              _user = null;
              _password.clear();
            }),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Đăng xuất'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: const Color(0xFFEEF2FF),
                  backgroundImage: avatar == null ? null : NetworkImage('$apiBaseUrl$avatar'),
                  child: avatar == null ? const Icon(Icons.person, size: 42) : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Xin chào, ${user['display_name'] ?? user['username'] ?? 'bạn'}!',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text('${user['email'] ?? ''}', style: const TextStyle(color: Color(0xFF667085))),
                const SizedBox(height: 18),
                const Text('Tài khoản của bạn đã sẵn sàng.'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
