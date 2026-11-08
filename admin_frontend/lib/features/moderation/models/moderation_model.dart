class AIAnalysisResult {
  final String predictedLabel;
  final double toxicScore;
  final double confidence;
  final bool isFlagged;
  final int severity;

  AIAnalysisResult({
    required this.predictedLabel,
    required this.toxicScore,
    required this.confidence,
    required this.isFlagged,
    required this.severity,
  });

  factory AIAnalysisResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return AIAnalysisResult(
      predictedLabel: data['predicted_label'] ?? 'CLEAN',
      toxicScore: (data['toxic_score'] as num).toDouble(),
      confidence: (data['confidence'] as num).toDouble(),
      isFlagged: data['is_flagged'] ?? false,
      severity: data['severity'] ?? 0,
    );
  }
}

class RiskAssessmentResult {
  final double riskScore;
  final String riskLevel;

  RiskAssessmentResult({required this.riskScore, required this.riskLevel});

  factory RiskAssessmentResult.fromJson(Map<String, dynamic> json) {
    final data = json['assessment'] ?? json;
    return RiskAssessmentResult(
      riskScore: (data['risk_score'] as num).toDouble(),
      riskLevel: data['risk_level'] ?? 'LOW',
    );
  }
}
