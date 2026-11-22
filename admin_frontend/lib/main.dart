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
  String _loggedUsername = "";
  String _loggedRole = "";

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
          ? MainShell(username: _loggedUsername, role: _loggedRole)
          : LoginScreen(
              onLoginSuccess: (username, role) {
                setState(() {
                  _isLoggedIn = true;
                  _loggedUsername = username;
                  _loggedRole = role;
                });
              },
            ),
    );
  }
}
