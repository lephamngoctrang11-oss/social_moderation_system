import 'package:dio/dio.dart';

import 'auth_api.dart';

class FeedApi {
  FeedApi()
    : _dio = Dio(
        BaseOptions(
          baseUrl: '$apiBaseUrl/api/user',
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
        ),
      ),
      _commentsDio = Dio(
        BaseOptions(
          baseUrl: '$apiBaseUrl/api/comments',
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Content-Type': 'application/json'},
        ),
      );

  final Dio _dio;
  final Dio _commentsDio;

  Options _auth(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<List<Map<String, dynamic>>> loadFeed() async {
    final response = await _dio.get('/feed');
    final payload = Map<String, dynamic>.from(response.data);
    return (payload['videos'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> loadRecommendations(String token) async {
    final response = await _dio.get('/recommendations', options: _auth(token));
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['videos'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> loadFollowingFeed(String token) async {
    final response = await _dio.get('/following/feed', options: _auth(token));
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['videos'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> recordView(int videoId, String token) async {
    final response = await _dio.post(
      '/videos/$videoId/view',
      options: _auth(token),
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> followUser(
    int userId,
    String token, {
    required bool follow,
  }) async {
    if (follow) {
      await _dio.post('/users/$userId/follow', options: _auth(token));
    } else {
      await _dio.delete('/users/$userId/follow', options: _auth(token));
    }
  }

  Future<List<Map<String, dynamic>>> loadFollowing(String token) async {
    final response = await _dio.get('/me/following', options: _auth(token));
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['users'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> loadMessageContacts(String token) async {
    final response = await _dio.get(
      '/me/message-contacts',
      options: _auth(token),
    );
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['users'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> shareVideo(int videoId, int recipientId, String token) async {
    await _dio.post(
      '/me/messages',
      data: {'video_id': videoId, 'recipient_id': recipientId},
      options: _auth(token),
    );
  }

  Future<List<Map<String, dynamic>>> loadMessages(String token) async {
    final response = await _dio.get('/me/messages', options: _auth(token));
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['messages'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> search(String query) async {
    final response = await _dio.get(
      '/search',
      queryParameters: {'q': query, 'limit': 20},
    );
    return Map<String, dynamic>.from(response.data);
  }

  Future<List<Map<String, dynamic>>> loadComments(int videoId) async {
    final response = await _dio.get('/videos/$videoId/comments');
    final payload = Map<String, dynamic>.from(response.data);
    return (payload['comments'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> loadMyInteractions(String token) async {
    final response = await _dio.get('/me/interactions', options: _auth(token));
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> loadMyPoints(String token) async {
    final response = await _dio.get('/me/points', options: _auth(token));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> loadFlaggedComments(String token) async {
    final response = await _dio.get(
      '/me/flagged-comments',
      options: _auth(token),
    );
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['comments'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> setLike(
    int videoId,
    String token, {
    required bool liked,
  }) async {
    final response = liked
        ? await _dio.post('/videos/$videoId/like', options: _auth(token))
        : await _dio.delete('/videos/$videoId/like', options: _auth(token));
    return Map<String, dynamic>.from(response.data);
  }

  Future<void> setSaved(
    int videoId,
    String token, {
    required bool saved,
  }) async {
    if (saved) {
      await _dio.post('/videos/$videoId/save', options: _auth(token));
    } else {
      await _dio.delete('/videos/$videoId/save', options: _auth(token));
    }
  }

  Future<List<Map<String, dynamic>>> loadCollection(
    String token,
    String collection,
  ) async {
    final response = await _dio.get(
      '/me/videos',
      queryParameters: {'collection': collection},
      options: _auth(token),
    );
    final payload = Map<String, dynamic>.from(response.data);
    return (payload['videos'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> loadMyProfile(String token) async {
    final response = await _dio.get('/me/profile', options: _auth(token));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> loadMyUploadedVideos(String token) async {
    final response = await _dio.get(
      '/me/profile/videos',
      options: _auth(token),
    );
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['videos'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createComment({
    required int videoId,
    required String content,
    required String token,
    int? parentCommentId,
  }) async {
    final response = await _commentsDio.post(
      '/',
      data: {
        'video_id': videoId,
        'content': content,
        if (parentCommentId != null) 'parent_comment_id': parentCommentId,
      },
      options: _auth(token),
    );
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> publishFlaggedComment(
    int commentId,
    String token,
  ) async {
    final response = await _commentsDio.post(
      '/$commentId/publish-after-warning',
      options: _auth(token),
    );
    return Map<String, dynamic>.from(response.data);
  }

  Future<int?> deleteComment(int commentId, String token) async {
    final response = await _dio.delete(
      '/comments/$commentId',
      options: _auth(token),
    );
    final payload = Map<String, dynamic>.from(response.data as Map);
    return (payload['comments_count'] as num?)?.toInt();
  }

  Future<List<Map<String, dynamic>>> loadNotifications(String token) async {
    final response = await _dio.get('/me/notifications', options: _auth(token));
    final payload = Map<String, dynamic>.from(response.data);
    return (payload['notifications'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> markNotificationRead(int id, String token) async {
    await _dio.post('/me/notifications/$id/read', options: _auth(token));
  }
}
