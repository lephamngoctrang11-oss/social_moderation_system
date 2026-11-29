import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import '../models/warning_model.dart';
import 'moderation_event.dart';
import 'moderation_state.dart';

class ModerationBloc extends Bloc<ModerationEvent, ModerationState> {
  final String baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  final String token;

  ModerationBloc({required this.token}) : super(ModerationInitial()) {
    on<FetchPendingWarnings>(_onFetchPendingWarnings);
    on<ResolveWarningEvent>(_onResolveWarning);
  }

  Future<void> _onFetchPendingWarnings(
    FetchPendingWarnings event,
    Emitter<ModerationState> emit,
  ) async {
    emit(ModerationLoading());
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/warnings/pending'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final warnings = data.map((e) => WarningModel.fromJson(e)).toList();
        emit(ModerationLoaded(warnings));
      } else {
        emit(
          ModerationError(
            "Lỗi tải danh sách chờ duyệt: ${response.statusCode}",
          ),
        );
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
        Uri.parse('$baseUrl/api/admin/warnings/${event.warningId}/resolve'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: json.encode({
          "admin_id": event.adminId,
          "action_name": event.actionName,
          "approve": event.approve,
          "notes": event.notes,
          "account_action": event.accountAction,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        emit(ModerationActionSuccess(data['message'] ?? "Xử lý thành công"));
        // Tự động làm mới lại danh sách sau khi xử lý xong
        add(FetchPendingWarnings());
      } else {
        emit(ModerationError("Lỗi xử lý cảnh cáo: ${response.statusCode}"));
      }
    } catch (e) {
      emit(ModerationError("Lỗi kết nối khi gửi yêu cầu: $e"));
    }
  }
}
