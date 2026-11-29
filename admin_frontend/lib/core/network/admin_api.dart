import 'package:dio/dio.dart';

class AdminApi {
  AdminApi({required this.token})
    : dio = Dio(
        BaseOptions(
          baseUrl: const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: 'http://127.0.0.1:8000',
          ),
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 20),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

  final String token;
  final Dio dio;

  String errorText(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] != null) return data['detail'].toString();
      return error.message ?? 'Không thể kết nối backend.';
    }
    return error.toString();
  }

  Future<Map<String, dynamic>> getMe() async =>
      Map<String, dynamic>.from((await dio.get('/api/admin/me')).data as Map);

  Future<Map<String, dynamic>> getUsers({
    String search = '',
    String? status,
    String? riskLevel,
    int offset = 0,
    int limit = 25,
  }) async => Map<String, dynamic>.from(
    (await dio.get('/api/admin/users', queryParameters: {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status != 'all') 'status': status,
      if (riskLevel != null && riskLevel != 'all') 'risk_level': riskLevel,
      'offset': offset,
      'limit': limit,
    })).data as Map,
  );

  Future<Map<String, dynamic>> getUser(int id) async =>
      Map<String, dynamic>.from((await dio.get('/api/admin/users/$id')).data as Map);

  Future<void> applyUserAction(int id, String action, String reason) async {
    await dio.post('/api/admin/users/$id/actions', data: {
      'action_type': action,
      'reason': reason,
    });
  }

  Future<Map<String, dynamic>> getVideos({
    String search = '',
    String? status,
    int offset = 0,
    int limit = 25,
  }) async => Map<String, dynamic>.from(
    (await dio.get('/api/admin/videos', queryParameters: {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status != 'all') 'status': status,
      'offset': offset,
      'limit': limit,
    })).data as Map,
  );

  Future<Map<String, dynamic>> getComments({
    String search = '',
    String? moderationStatus,
    String? label,
    int offset = 0,
    int limit = 50,
  }) async => Map<String, dynamic>.from(
    (await dio.get('/api/admin/comments', queryParameters: {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (moderationStatus != null && moderationStatus != 'all') 'moderation_status': moderationStatus,
      if (label != null && label != 'all') 'label': label,
      'offset': offset,
      'limit': limit,
    })).data as Map,
  );

  Future<void> setCommentStatus(int id, String status, String reason) async {
    await dio.patch('/api/admin/comments/$id/status', data: {
      'moderation_status': status,
      'reason': reason,
    });
  }

  Future<void> setVideoStatus(int id, String status, String reason) async {
    await dio.patch('/api/admin/videos/$id/status', data: {
      'status': status,
      'reason': reason,
    });
  }

  Future<Map<String, dynamic>> getAuditLogs({String? targetEntity, int offset = 0, int limit = 50}) async =>
      Map<String, dynamic>.from((await dio.get('/api/admin/audit-logs', queryParameters: {
        if (targetEntity != null && targetEntity != 'all') 'target_entity': targetEntity,
        'offset': offset,
        'limit': limit,
      })).data as Map);

  Future<Map<String, dynamic>> getAiStatus() async =>
      Map<String, dynamic>.from((await dio.get('/api/admin/ai/status')).data as Map);

  Future<Map<String, dynamic>> analyzeComment(String text) async =>
      Map<String, dynamic>.from((await dio.post('/api/admin/ai/analyze', data: {
        'comment_text': text,
      })).data as Map);

  Future<List<dynamic>> getNotifications({bool unreadOnly = true}) async {
    final response = await dio.get('/api/admin/notifications', queryParameters: {
      'unread_only': unreadOnly,
    });
    final data = Map<String, dynamic>.from(response.data as Map);
    return (data['notifications'] as List<dynamic>? ?? const []);
  }

  Future<void> markNotificationRead(int id) async {
    await dio.post('/api/admin/notifications/$id/read');
  }

  Future<Map<String, dynamic>> getWarning(int id) async =>
      Map<String, dynamic>.from((await dio.get('/api/admin/warnings/$id')).data as Map);
}
