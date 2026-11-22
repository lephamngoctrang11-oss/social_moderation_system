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
      );

  final Dio _dio;

  Future<List<Map<String, dynamic>>> loadFeed() async {
    final response = await _dio.get('/feed');
    final payload = Map<String, dynamic>.from(response.data);
    return (payload['videos'] as List<dynamic>)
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
}
