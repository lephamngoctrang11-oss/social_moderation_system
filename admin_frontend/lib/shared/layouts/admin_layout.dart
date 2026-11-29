import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/moderation/screens/moderation_screen.dart';
import '../../features/moderation/bloc/moderation_bloc.dart';

class AdminLayout extends StatelessWidget {
  final Widget child;
  final String
  currentRoute; // Để biết đang đứng ở trang nào, sáng icon Sidebar tương ứng
  final String username;
  final String role;
  final String token;
  final int adminId;

  const AdminLayout({
    Key? key,
    required this.child,
    required this.currentRoute,
    required this.username,
    required this.role,
    required this.token,
    required this.adminId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // Nền Dark Slate chung
      body: Row(
        children: [
          // ================= 1. SIDEBAR DÙNG CHUNG =================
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

                // Các mục Menu
                _buildSidebarItem(
                  context,
                  icon: Icons.dashboard_rounded,
                  title: "Tổng quan Dashboard",
                  route: "/dashboard",
                  isActive: currentRoute == "/dashboard",
                ),
                _buildSidebarItem(
                  context,
                  icon: Icons.warning_amber_rounded,
                  title: "Hàng chờ Kiểm duyệt",
                  route: "/moderation",
                  isActive: currentRoute == "/moderation",
                ),
                _buildSidebarItem(
                  context,
                  icon: Icons.people_alt_rounded,
                  title: "Quản lý Người dùng",
                  route: "/users",
                  isActive: currentRoute == "/users",
                ),
                _buildSidebarItem(
                  context,
                  icon: Icons.video_library_rounded,
                  title: "Quản lý Video",
                  route: "/videos",
                  isActive: currentRoute == "/videos",
                ),
                _buildSidebarItem(
                  context,
                  icon: Icons.bar_chart_rounded,
                  title: "Báo cáo & Thống kê AI",
                  route: "/reports",
                  isActive: currentRoute == "/reports",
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
                      // Xử lý đăng xuất về màn hình login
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

          // ================= 2. NỘI DUNG BÊN PHẢI (TOP BAR + BODY) =================
          Expanded(
            child: Column(
              children: [
                // --- TOP BAR CHUNG (THÔNG TIN ADMIN GÓC PHẢI) ---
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
                            onPressed: () {},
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
                                username.isNotEmpty
                                    ? username.substring(0, 2).toUpperCase()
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
                                username.isNotEmpty
                                    ? username
                                    : "Administrator",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                role.isNotEmpty
                                    ? role.toUpperCase()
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

                // --- BODY ĐỘNG CỦA TỪNG TRANG ---
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget vẽ từng item trong Sidebar và xử lý chuyển trang mượt mà
  Widget _buildSidebarItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
    required bool isActive,
  }) {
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
          if (isActive) return; // Nếu đang ở trang đó rồi thì thôi

          // Điều hướng sang trang tương ứng kèm theo truyền thông tin username & role
          if (route == "/dashboard") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    DashboardContent(username: username, role: role, token: token),
              ),
            );
          } else if (route == "/moderation") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => BlocProvider(
                  create: (context) => ModerationBloc(token: token),
                  child: ModerationContent(adminId: adminId, role: role, token: token),
                ),
              ),
            );
          }
          // Thêm các route khác ở đây khi anh làm thêm trang Quản lý người dùng, Video...
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
