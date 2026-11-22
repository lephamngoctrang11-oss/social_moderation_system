import 'package:admin_frontend/features/dashboard/bloc/dashboard_analytics_bloc.dart';
import 'package:admin_frontend/features/dashboard/bloc/dashboard_analytics_event.dart';
import 'package:admin_frontend/features/dashboard/bloc/dashboard_analytics_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../widgets/analytics_chart_card.dart';

class DashboardContent extends StatefulWidget {
  final String username;
  final String role;

  const DashboardContent({Key? key, required this.username, required this.role})
    : super(key: key);

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  String _selectedFilter = "week";
  String _viewMode = "all"; // "all", "violations", "users", "videos"
  TextEditingController _startController = TextEditingController();
  TextEditingController _endController = TextEditingController();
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
          DashboardAnalyticsBloc()
            ..add(FetchAnalytics(filterType: _selectedFilter)),
      child: Builder(
        builder: (context) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- HEADER & BỘ LỌC THỜI GIAN ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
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
                    // Bộ lọc thời gian (Tuần, Tháng, Năm, Tùy chỉnh)
                    Row(
                      children: [
                        _buildFilterButton(context, "Tuần này", "week"),
                        const SizedBox(width: 8),
                        _buildFilterButton(context, "Tháng này", "month"),
                        const SizedBox(width: 8),
                        _buildFilterButton(context, "Năm nay", "year"),
                        const SizedBox(width: 8),
                        _buildFilterButton(context, "Tùy chỉnh", "custom"),
                      ],
                    ),
                  ],
                ),

                // Nếu chọn Tùy chỉnh hiển thị thêm ô chọn ngày
                if (_selectedFilter == "custom") ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      SizedBox(
                        width: 180,
                        child: TextField(
                          controller: _startController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Từ ngày (YYYY-MM-DD)",
                            labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                          onTap: () => _pickDate(_startController),
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 180,
                        child: TextField(
                          controller: _endController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Đến ngày (YYYY-MM-DD)",
                            labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                          onTap: () => _pickDate(_endController),
                        ),
                      ),
                      const SizedBox(width: 16),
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildViewModeTab("Xem tất cả", "all"),
                      _buildViewModeTab("Biểu đồ Vi phạm", "violations"),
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
                              title:
                                  "Tần suất Vi phạm Nội dung (AI Violations)",
                              color: Colors.redAccent,
                              data: state.analytics,
                              valueSelector: (e) => e.violations,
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
