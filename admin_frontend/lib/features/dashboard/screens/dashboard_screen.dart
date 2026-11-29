import 'package:admin_frontend/features/dashboard/bloc/dashboard_analytics_bloc.dart';
import 'package:admin_frontend/features/dashboard/bloc/dashboard_analytics_event.dart';
import 'package:admin_frontend/features/dashboard/bloc/dashboard_analytics_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:admin_frontend/core/network/admin_api.dart';
import '../widgets/analytics_chart_card.dart';

class DashboardContent extends StatefulWidget {
  final String username;
  final String role;
  final String token;

  const DashboardContent({Key? key, required this.username, required this.role, required this.token})
    : super(key: key);

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  late final AdminApi _api = AdminApi(token: widget.token);
  late Future<Map<String, dynamic>> _statsFuture;
  String _selectedFilter = "week";
  String _viewMode = "all"; // all dashboard measures
  TextEditingController _startController = TextEditingController();
  TextEditingController _endController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadStats() async =>
      Map<String, dynamic>.from((await _api.dio.get('/api/admin/dashboard/stats')).data as Map);

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context, // context của State
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
    );

    if (picked != null) {
      controller.text =
          "${picked.year.toString().padLeft(4, '0')}-"
          "${picked.month.toString().padLeft(2, '0')}-"
          "${picked.day.toString().padLeft(2, '0')}";
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          DashboardAnalyticsBloc(token: widget.token)
            ..add(FetchAnalytics(filterType: _selectedFilter)),
      child: Builder(
        builder: (context) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<Map<String, dynamic>>(
                  future: _statsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(_api.errorText(snapshot.error!), style: const TextStyle(color: Color(0xFFF87171))),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 20),
                        child: LinearProgressIndicator(minHeight: 2),
                      );
                    }
                    final data = snapshot.data!;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 12,
                        children: [
                          _statCard('Tài khoản', data['total_users'], Icons.people_alt_outlined, const Color(0xFF60A5FA)),
                          _statCard('Video mô phỏng', data['total_videos'], Icons.video_library_outlined, const Color(0xFF2DD4BF)),
                          _statCard('Bình luận', data['total_comments'], Icons.forum_outlined, const Color(0xFFA78BFA)),
                          _statCard('Chờ kiểm duyệt', data['pending_warnings'], Icons.warning_amber_rounded, const Color(0xFFFBBF24)),
                          _statCard('Vi phạm xác nhận', data['confirmed_violations'], Icons.gavel_rounded, const Color(0xFFF87171)),
                          _statCard('Rủi ro cao', data['high_risk_users'], Icons.shield_outlined, const Color(0xFFFB923C)),
                        ],
                      ),
                    );
                  },
                ),
                // --- HEADER & BỘ LỌC THỜI GIAN ---
                Wrap(
                  spacing: 20,
                  runSpacing: 14,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: MediaQuery.sizeOf(context).width < 700
                          ? double.infinity
                          : 430,
                      child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Hệ thống Thống kê & Phân tích",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Dữ liệu phân tích nâng cao theo thời gian thực từ SQL Server.",
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                      ),
                    ),
                    // Bộ lọc thời gian (Tuần, Tháng, Năm, Tùy chỉnh)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterButton(context, "Tuần này", "week"),
                        _buildFilterButton(context, "Tháng này", "month"),
                        _buildFilterButton(context, "Năm nay", "year"),
                        _buildFilterButton(context, "Tùy chỉnh", "custom"),
                      ],
                    ),
                  ],
                ),

                // Nếu chọn Tùy chỉnh hiển thị thêm ô chọn ngày
                if (_selectedFilter == "custom") ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 180,
                        child: TextField(
                          controller: _startController,
                          readOnly: true,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Từ ngày (YYYY-MM-DD)",
                            labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                          onTap: () => _pickDate(_startController),
                        ),
                      ),
                      SizedBox(
                        width: 180,
                        child: TextField(
                          controller: _endController,
                          readOnly: true,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Đến ngày (YYYY-MM-DD)",
                            labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                          onTap: () => _pickDate(_endController),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF60A5FA),
                          foregroundColor: const Color(0xFF111827),
                        ),
                        onPressed: () {
                          BlocProvider.of<DashboardAnalyticsBloc>(context).add(
                            FetchAnalytics(
                              filterType: "custom",
                              startDate: _startController.text,
                              endDate: _endController.text,
                            ),
                          );
                        },
                        child: const Text("Áp dụng lọc"),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                // --- NÚT CHUYỂN ĐỔI CHẾ ĐỘ XEM BIỂU ĐỒ ---
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF1F2937)),
                  ),
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _buildViewModeTab("Xem tất cả", "all"),
                      _buildViewModeTab("Biểu đồ Vi phạm", "violations"),
                      _buildViewModeTab("Cảnh báo AI", "ai_flags"),
                      _buildViewModeTab("Tài khoản Đăng ký mới", "users"),
                      _buildViewModeTab("Video Tải lên", "videos"),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // --- KHU VỰC HIỂN THỊ BIỂU ĐỒ ---
                BlocBuilder<DashboardAnalyticsBloc, DashboardAnalyticsState>(
                  builder: (context, state) {
                    if (state is AnalyticsLoading) {
                      return const Center(
                        heightFactor: 5,
                        child: CircularProgressIndicator(
                          color: Color(0xFF60A5FA),
                        ),
                      );
                    } else if (state is AnalyticsLoaded) {
                      if (state.analytics.isEmpty) {
                        return const Center(
                          child: Text(
                            "Không có dữ liệu trong khoảng thời gian này.",
                            style: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          if (_viewMode == "all" || _viewMode == "violations")
                            buildChartCard(
                              title: "Vi phạm đã được admin xác nhận",
                              color: Colors.redAccent,
                              data: state.analytics,
                              valueSelector: (e) => e.violations,
                            ),
                          if (_viewMode == "all") const SizedBox(height: 24),
                          if (_viewMode == "all" || _viewMode == "ai_flags")
                            buildChartCard(
                              title: "Cảnh báo do AI gắn cờ",
                              color: Colors.orangeAccent,
                              data: state.analytics,
                              valueSelector: (e) => e.aiFlags,
                            ),
                          if (_viewMode == "all") const SizedBox(height: 24),
                          if (_viewMode == "all" || _viewMode == "users")
                            buildChartCard(
                              title: "Lượng Người dùng Đăng ký Mới (New Users)",
                              color: Colors.blueAccent,
                              data: state.analytics,
                              valueSelector: (e) => e.newUsers,
                            ),
                          if (_viewMode == "all") const SizedBox(height: 24),
                          if (_viewMode == "all" || _viewMode == "videos")
                            buildChartCard(
                              title:
                                  "Lượng Video Tải lên Hệ thống (Videos Uploaded)",
                              color: Colors.tealAccent,
                              data: state.analytics,
                              valueSelector: (e) => e.videos,
                            ),
                        ],
                      );
                    } else if (state is AnalyticsError) {
                      return Center(
                        child: Text(
                          state.message,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statCard(String title, dynamic value, IconData icon, Color color) => Container(
    width: 205,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF111827),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFF243044)),
    ),
    child: Row(children: [
      CircleAvatar(backgroundColor: color.withOpacity(.12), child: Icon(icon, color: color, size: 20)),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
        const SizedBox(height: 4),
        Text('${value ?? 0}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
      ]),
    ]),
  );

  Widget _buildFilterButton(BuildContext context, String title, String type) {
    bool isSelected = _selectedFilter == type;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected
            ? const Color(0xFF60A5FA)
            : const Color(0xFF111827),
        foregroundColor: isSelected ? const Color(0xFF111827) : Colors.white,
        side: const BorderSide(color: Color(0xFF374151)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: () {
        setState(() => _selectedFilter = type);
        if (type != "custom") {
          BlocProvider.of<DashboardAnalyticsBloc>(
            context,
          ).add(FetchAnalytics(filterType: type));
        }
      },
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildViewModeTab(String title, String mode) {
    bool isSelected = _viewMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _viewMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1F2937) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF9CA3AF),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
