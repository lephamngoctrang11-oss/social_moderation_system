import 'package:admin_frontend/features/moderation/bloc/moderation_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/moderation/screens/moderation_screen.dart';
import '../../features/moderation/bloc/moderation_bloc.dart';

class MainShell extends StatefulWidget {
  final String username;
  final String role;

  const MainShell({Key? key, required this.username, required this.role})
    : super(key: key);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Quản lý chỉ mục trang đang chọn (0: Dashboard, 1: Moderation, ...)
  int _currentIndex = 0;

  Future<void> _showNotifications() async {
    try {
      final response = await Dio().get(
        'http://127.0.0.1:8000/api/admin/notifications',
        queryParameters: {'unread_only': true},
      );
      final payload = Map<String, dynamic>.from(response.data as Map);
      final notifications = (payload['notifications'] as List<dynamic>? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: ListView(
              children: [
                const ListTile(
                  title: Text('Thông báo kiểm duyệt', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                if (notifications.isEmpty)
                  const ListTile(title: Text('Không có cảnh báo mới.')),
                ...notifications.map((item) => ListTile(
                  leading: const Icon(Icons.shield_outlined, color: Colors.orange),
                  title: Text((item['title'] ?? '').toString()),
                  subtitle: Text((item['message'] ?? '').toString()),
                  onTap: () async {
                    final id = (item['notification_id'] as num).toInt();
                    try {
                      await Dio().post(
                        'http://127.0.0.1:8000/api/admin/notifications/$id/read',
                      );
                    } catch (_) {}
                  },
                )),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không tải được thông báo: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Danh sách các trang bên trong khung quản trị
    final List<Widget> _pages = [
      DashboardContent(username: widget.username, role: widget.role),
      BlocProvider(
        create: (context) => ModerationBloc()..add(FetchPendingWarnings()),
        child: const ModerationContent(),
      ),
      // Sau này có thêm trang Quản lý User, Video... chỉ việc nhét vào đây
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // Nền Dark Slate chung
      body: Row(
        children: [
          // ================= 1. SIDEBAR CỐ ĐỊNH BÊN TRÁI =================
          Container(
            width: 260,
            color: const Color(0xFF111827),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo Sidebar
                Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.centerLeft,
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFF1F2937)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2937),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          color: Color(0xFF60A5FA),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        "Moderation Admin",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Các mục Menu (Chỉ đổi _currentIndex thay vì Navigator.push)
                _buildSidebarItem(
                  index: 0,
                  icon: Icons.dashboard_rounded,
                  title: "Tổng quan Dashboard",
                ),
                _buildSidebarItem(
                  index: 1,
                  icon: Icons.warning_amber_rounded,
                  title: "Hàng chờ Kiểm duyệt",
                ),
                _buildSidebarItem(
                  index: 2,
                  icon: Icons.people_alt_rounded,
                  title: "Quản lý Người dùng",
                ),
                _buildSidebarItem(
                  index: 3,
                  icon: Icons.video_library_rounded,
                  title: "Quản lý Video",
                ),
                _buildSidebarItem(
                  index: 4,
                  icon: Icons.bar_chart_rounded,
                  title: "Báo cáo & Thống kê AI",
                ),

                const Spacer(),

                // Nút đăng xuất
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade400,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      backgroundColor: Colors.red.withOpacity(0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      "Đăng xuất hệ thống",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ================= 2. KHUNG PHẢI (TOP BAR CỐ ĐỊNH + NỘI DUNG THAY ĐỔI) =================
          Expanded(
            child: Column(
              children: [
                // --- TOP BAR CỐ ĐỊNH ---
                Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  decoration: const BoxDecoration(
                    color: Color(0xFF111827),
                    border: Border(
                      bottom: BorderSide(color: Color(0xFF1F2937)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Hệ thống Quản trị Nội dung & AI Moderation",
                        style: TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.notifications_outlined,
                              color: Color(0xFF9CA3AF),
                              size: 22,
                            ),
                            onPressed: _showNotifications,
                          ),
                          const SizedBox(width: 16),
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF60A5FA),
                                width: 1.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: const Color(0xFF1F2937),
                              child: Text(
                                widget.username.isNotEmpty
                                    ? widget.username
                                          .substring(0, 2)
                                          .toUpperCase()
                                    : "AD",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.username.isNotEmpty
                                    ? widget.username
                                    : "Administrator",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.role.isNotEmpty
                                    ? widget.role.toUpperCase()
                                    : "MODERATOR",
                                style: const TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // --- PHẦN Ở GIỮA THAY ĐỔI TỨC THÌ KHI BẤM MENU ---
                Expanded(
                  child: IndexedStack(index: _currentIndex, children: _pages),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required String title,
  }) {
    bool isActive = _currentIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF1F2937) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isActive ? const Color(0xFF60A5FA) : const Color(0xFF9CA3AF),
          size: 20,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : const Color(0xFF9CA3AF),
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        onTap: () {
          setState(() {
            _currentIndex =
                index; // Chỉ đổi index, tuyệt đối không gọi Navigator.push lại khung ngoài!
          });
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
