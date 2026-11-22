// class DashboardStatsModel {
//   final int totalUsers;
//   final int totalVideos;
//   final int totalComments;
//   final int pendingWarnings;

//   DashboardStatsModel({
//     required this.totalUsers,
//     required this.totalVideos,
//     required this.totalComments,
//     required this.pendingWarnings,
//   });

//   factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
//     return DashboardStatsModel(
//       totalUsers: json['total_users'] ?? 0,
//       totalVideos: json['total_videos'] ?? 0,
//       totalComments: json['total_comments'] ?? 0,
//       pendingWarnings: json['pending_warnings'] ?? 0,
//     );
//   }

// }
class ChartItem {
  final String label;
  final int count;

  ChartItem({required this.label, required this.count});

  factory ChartItem.fromJson(Map<String, dynamic> json) {
    return ChartItem(label: json['label'] ?? '', count: json['count'] ?? 0);
  }
}

class DashboardStatsModel {
  final int totalUsers;
  final int totalVideos;
  final int totalComments;
  final int pendingWarnings;
  final List<ChartItem> chartData; // Danh sách dữ liệu biểu đồ

  DashboardStatsModel({
    required this.totalUsers,
    required this.totalVideos,
    required this.totalComments,
    required this.pendingWarnings,
    required this.chartData,
  });

  factory DashboardStatsModel.fromJson(
    Map<String, dynamic> statsJson,
    List<dynamic> chartJson,
  ) {
    return DashboardStatsModel(
      totalUsers: statsJson['total_users'] ?? 0,
      totalVideos: statsJson['total_videos'] ?? 0,
      totalComments: statsJson['total_comments'] ?? 0,
      pendingWarnings: statsJson['pending_warnings'] ?? 0,
      chartData: chartJson.map((e) => ChartItem.fromJson(e)).toList(),
    );
  }
}
