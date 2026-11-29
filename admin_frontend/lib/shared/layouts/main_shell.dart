import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:admin_frontend/features/ai/screens/ai_review_screen.dart';
import 'package:admin_frontend/features/audit/screens/audit_log_screen.dart';
import 'package:admin_frontend/features/comments/screens/comment_management_screen.dart';
import 'package:admin_frontend/features/dashboard/screens/dashboard_screen.dart';
import 'package:admin_frontend/features/moderation/bloc/moderation_bloc.dart';
import 'package:admin_frontend/features/moderation/bloc/moderation_event.dart';
import 'package:admin_frontend/features/moderation/screens/moderation_screen.dart';
import 'package:admin_frontend/features/users/screens/user_management_screen.dart';
import 'package:admin_frontend/features/videos/screens/video_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MainShell extends StatefulWidget {
  final int adminId;
  final String username;
  final String role;
  final String token;
  final VoidCallback onLogout;

  const MainShell({
    super.key,
    required this.adminId,
    required this.username,
    required this.role,
    required this.token,
    required this.onLogout,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  late final AdminApi _api = AdminApi(token: widget.token);

  static const _titles = [
    'Tổng quan',
    'Hàng chờ kiểm duyệt',
    'Quản lý bình luận',
    'Quản lý tài khoản',
    'Quản lý video',
    'Phòng thử AI',
    'Nhật ký quản trị',
  ];

  Future<void> _showNotifications() async {
    try {
      // Show both read and unread items so admins can return to older alerts.
      final items = await _api.getNotifications(unreadOnly: false);
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: const Color(0xFF111827),
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 8, 22, 14),
                  child: Text('Thông báo kiểm duyệt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                ),
                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text('Không có cảnh báo mới.', style: TextStyle(color: Color(0xFF9CA3AF))))
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF253044)),
                          itemBuilder: (_, index) {
                            final item = Map<String, dynamic>.from(items[index] as Map);
                            final id = (item['notification_id'] as num).toInt();
                            return ListTile(
                              leading: const CircleAvatar(backgroundColor: Color(0xFF3A2F16), child: Icon(Icons.shield_outlined, color: Colors.amber)),
                              title: Text((item['title'] ?? 'Cảnh báo').toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              subtitle: Text((item['message'] ?? '').toString(), style: const TextStyle(color: Color(0xFFB8C0CC))),
                              trailing: item['is_read'] == true ? null : const Icon(Icons.circle, size: 9, color: Color(0xFF60A5FA)),
                              onTap: () async {
                                try {
                                  await _api.markNotificationRead(id);
                                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                                } catch (error) {
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text(_api.errorText(error))));
                                  }
                                }
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) _showMessage(_api.errorText(error));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardContent(username: widget.username, role: widget.role, token: widget.token),
      BlocProvider(
        create: (_) => ModerationBloc(token: widget.token)..add(FetchPendingWarnings()),
        child: ModerationContent(adminId: widget.adminId, role: widget.role, token: widget.token),
      ),
      CommentManagementScreen(token: widget.token),
      UserManagementScreen(token: widget.token, role: widget.role),
      VideoManagementScreen(token: widget.token),
      AiReviewScreen(token: widget.token),
      AuditLogScreen(token: widget.token),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      body: Row(
        children: [
          NavigationRail(
            minWidth: 76,
            minExtendedWidth: 245,
            extended: MediaQuery.sizeOf(context).width >= 1180,
            backgroundColor: const Color(0xFF111827),
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) => setState(() => _currentIndex = index),
            leading: Padding(
              padding: const EdgeInsets.fromLTRB(0, 18, 0, 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shield_rounded, color: Color(0xFF60A5FA), size: 25),
                  if (MediaQuery.sizeOf(context).width >= 1180) ...[
                    const SizedBox(width: 12),
                    const Text('MODERATION', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                  ],
                ],
              ),
            ),
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: Text('Tổng quan')),
              NavigationRailDestination(icon: Icon(Icons.rule_folder_outlined), selectedIcon: Icon(Icons.rule_folder_rounded), label: Text('Kiểm duyệt')),
              NavigationRailDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum_rounded), label: Text('Bình luận')),
              NavigationRailDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: Text('Tài khoản')),
              NavigationRailDestination(icon: Icon(Icons.video_library_outlined), selectedIcon: Icon(Icons.video_library), label: Text('Video')),
              NavigationRailDestination(icon: Icon(Icons.psychology_outlined), selectedIcon: Icon(Icons.psychology), label: Text('Thử AI')),
              NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: Text('Audit log')),
            ],
            selectedIconTheme: const IconThemeData(color: Color(0xFF60A5FA)),
            unselectedIconTheme: const IconThemeData(color: Color(0xFF9CA3AF)),
            selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            unselectedLabelTextStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            trailing: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: IconButton(
                tooltip: 'Đăng xuất',
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFF87171)),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  decoration: const BoxDecoration(
                    color: Color(0xFF111827),
                    border: Border(bottom: BorderSide(color: Color(0xFF1F2937))),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(_titles[_currentIndex], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                      IconButton(onPressed: _showNotifications, tooltip: 'Thông báo', icon: const Icon(Icons.notifications_outlined, color: Color(0xFFCBD5E1))),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: const Color(0xFF24364D),
                        child: Text(widget.username.isEmpty ? 'AD' : widget.username.substring(0, 1).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.username, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          Text(widget.role.toUpperCase(), style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, letterSpacing: .8)),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(child: IndexedStack(index: _currentIndex, children: pages)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
