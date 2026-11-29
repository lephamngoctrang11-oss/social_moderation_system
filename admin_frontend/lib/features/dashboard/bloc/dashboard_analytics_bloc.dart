// dashboard_analytics_bloc.dart
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../models/analytics_item.dart';
import 'dashboard_analytics_event.dart';
import 'dashboard_analytics_state.dart';

class DashboardAnalyticsBloc
    extends Bloc<DashboardAnalyticsEvent, DashboardAnalyticsState> {
  final String baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  final String token;

  DashboardAnalyticsBloc({required this.token}) : super(AnalyticsInitial()) {
    on<FetchAnalytics>(_onFetchAnalytics);
  }

  Future<void> _onFetchAnalytics(
    FetchAnalytics event,
    Emitter<DashboardAnalyticsState> emit,
  ) async {
    emit(AnalyticsLoading());
    try {
      String url =
          '$baseUrl/api/admin/dashboard/analytics?filter_type=${event.filterType}';
      if (event.filterType == 'custom' &&
          event.startDate != null &&
          event.endDate != null) {
        url += '&start_date=${event.startDate}&end_date=${event.endDate}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> list = data['analytics'];
        final items = list.map((e) => AnalyticsItem.fromJson(e)).toList();
        emit(AnalyticsLoaded(items, event.filterType));
      } else {
        emit(AnalyticsError("Không thể tải dữ liệu biểu đồ."));
      }
    } catch (e) {
      emit(AnalyticsError("Lỗi kết nối Backend: $e"));
    }
  }
}
