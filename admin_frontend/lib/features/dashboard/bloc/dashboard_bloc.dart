import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import '../models/dashboard_stats_model.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  // Trỏ đúng endpoint API admin dashboard của anh
  final String baseUrl = "http://127.0.0.1:8000/api/admin";

  DashboardBloc() : super(DashboardInitial()) {
    on<FetchDashboardStats>(_onFetchDashboardStats);
  }
  Future<void> _onFetchDashboardStats(
    FetchDashboardStats event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardLoading());
    try {
      // Gọi đồng thời API thống kê tổng quan và API biểu đồ
      final statsResponse = await http.get(
        Uri.parse('$baseUrl/dashboard/stats'),
      );
      final chartResponse = await http.get(
        Uri.parse('$baseUrl/dashboard/chart-stats'),
      );

      if (statsResponse.statusCode == 200 && chartResponse.statusCode == 200) {
        final statsData = json.decode(statsResponse.body);
        final chartJson = json.decode(chartResponse.body)['chart_data'] as List;

        final stats = DashboardStatsModel.fromJson(statsData, chartJson);
        emit(DashboardLoaded(stats));
      } else {
        emit(DashboardError("Lỗi tải dữ liệu từ server."));
      }
    } catch (e) {
      emit(DashboardError("Không thể kết nối đến Backend: $e"));
    }
  }
}
