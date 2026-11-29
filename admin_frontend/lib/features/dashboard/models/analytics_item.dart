class AnalyticsItem {
  final String label;
  final int violations;
  final int aiFlags;
  final int newUsers;
  final int videos;

  AnalyticsItem({
    required this.label,
    required this.violations,
    required this.aiFlags,
    required this.newUsers,
    required this.videos,
  });

  factory AnalyticsItem.fromJson(Map<String, dynamic> json) {
    return AnalyticsItem(
      label: json['label'] ?? '',
      violations: json['violations'] ?? 0,
      aiFlags: json['ai_flags'] ?? 0,
      newUsers: json['new_users'] ?? 0,
      videos: json['videos'] ?? 0,
    );
  }
}
