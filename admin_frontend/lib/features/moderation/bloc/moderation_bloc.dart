import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import '../models/warning_model.dart';
import 'moderation_event.dart';
import 'moderation_state.dart';

class ModerationBloc extends Bloc<ModerationEvent, ModerationState> {
  // Đổi port hoặc IP nếu Backend chạy khác địa chỉ (127.0.0.1:8000)
  final String baseUrl = "http://127.0.0.1:8000/api/admin";

  ModerationBloc() : super(ModerationInitial()) {
    on<FetchPendingWarnings>(_onFetchPendingWarnings);
    on<ResolveWarningEvent>(_onResolveWarning);
  }

  Future<void> _onFetchPendingWarnings(
    FetchPendingWarnings event,
    Emitter<ModerationState> emit,
  ) async {
    emit(ModerationLoading());
    try {
      final response = await http.get(Uri.parse('$baseUrl/warnings/pending'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final warnings = data.map((e) => WarningModel.fromJson(e)).toList();
        emit(ModerationLoaded(warnings));
      } else {
        emit(ModerationError("Lỗi tải dữ liệu: ${response.statusCode}"));
      }
    } catch (e) {
      emit(ModerationError("Không thể kết nối đến Backend: $e"));
    }
  }

  Future<void> _onResolveWarning(
    ResolveWarningEvent event,
    Emitter<ModerationState> emit,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/warnings/${event.warningId}/resolve'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "admin_id": event.adminId,
          "action_name": event.actionName,
          "approve": event.approve,
          "notes": event.approve
              ? "Admin confirmed violation"
              : "Admin rejected false positive",
        }),
      );

      if (response.statusCode == 200) {
        emit(
          ModerationActionSuccess(
            "Đã xử lý thành công cảnh cáo #${event.warningId}",
          ),
        );
        // Tự động load lại danh sách sau khi thao tác
        add(FetchPendingWarnings());
      } else {
        emit(ModerationError("Xử lý thất bại: ${response.body}"));
      }
    } catch (e) {
      emit(ModerationError("Lỗi kết nối: $e"));
    }
  }
}
