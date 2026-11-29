class WarningModel {
  final int warningId;
  final String content;
  final String author;
  final String predictedLabel;
  final double toxicScore;
  final String priority;
  final String createdAt;
  final int userId;
  final double confidence;
  final String modelVersion;
  final String accountStatus;
  final int accountScore;

  WarningModel({
    required this.warningId,
    required this.content,
    required this.author,
    required this.predictedLabel,
    required this.toxicScore,
    required this.priority,
    required this.createdAt,
    this.userId = 0,
    this.confidence = 0,
    this.modelVersion = '',
    this.accountStatus = 'unknown',
    this.accountScore = 0,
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
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      modelVersion: (json['model_version'] ?? '').toString(),
      accountStatus: (json['account_status'] ?? 'unknown').toString(),
      accountScore: (json['account_score'] as num?)?.toInt() ?? 0,
    );
  }
}
