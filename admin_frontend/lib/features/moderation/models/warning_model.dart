class WarningModel {
  final int warningId;
  final String content;
  final String author;
  final String predictedLabel;
  final double toxicScore;
  final String priority;
  final String createdAt;

  WarningModel({
    required this.warningId,
    required this.content,
    required this.author,
    required this.predictedLabel,
    required this.toxicScore,
    required this.priority,
    required this.createdAt,
  });

  factory WarningModel.fromJson(Map<String, dynamic> json) {
    return WarningModel(
      warningId: json['warning_id'] ?? 0,
      content: json['content'] ?? '',
      author: json['author'] ?? 'Unknown',
      predictedLabel: json['predicted_label'] ?? 'Normal',
      toxicScore: (json['toxic_score'] as num?)?.toDouble() ?? 0.0,
      priority: json['priority'] ?? 'MEDIUM',
      createdAt: json['created_at'] ?? '',
    );
  }
}
