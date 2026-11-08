import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'http://localhost:8000/api/v1',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  Future<Map<String, dynamic>> analyzeComment(String text) async {
    final response = await dio.post(
      '/moderation/analyze-comment',
      data: {'comment_text': text},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> evaluateRisk({
    required int userId,
    required int totalViolations,
    required int highSeverityCount,
    required int recentToxicComments,
  }) async {
    final response = await dio.post(
      '/moderation/evaluate-user-risk',
      data: {
        'user_id': userId,
        'total_violations': totalViolations,
        'high_severity_count': highSeverityCount,
        'recent_toxic_comments': recentToxicComments,
      },
    );
    return response.data;
  }
}
