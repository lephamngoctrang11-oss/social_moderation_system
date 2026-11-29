import 'package:admin_frontend/shared/layouts/main_shell.dart';
import 'package:flutter/material.dart';
import 'features/auth/screens/login_screen.dart';

void main() {
  runApp(const AdminApp());
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  bool _isLoggedIn = false;
  int _adminId = 0;
  String _loggedUsername = "";
  String _loggedRole = "";
  String _accessToken = "";

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Social Moderation Admin Panel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: _isLoggedIn
          ? MainShell(
              adminId: _adminId,
              username: _loggedUsername,
              role: _loggedRole,
              token: _accessToken,
              onLogout: () => setState(() {
                _isLoggedIn = false;
                _adminId = 0;
                _accessToken = '';
              }),
            )
          : LoginScreen(
              onLoginSuccess: (userId, username, role, token) {
                setState(() {
                  _isLoggedIn = true;
                  _adminId = userId;
                  _loggedUsername = username;
                  _loggedRole = role;
                  _accessToken = token;
                });
              },
            ),
    );
  }
}
