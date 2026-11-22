import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/moderation_bloc.dart';
import '../bloc/moderation_event.dart';
import '../bloc/moderation_state.dart';
import '../models/warning_model.dart';

class ModerationContent extends StatelessWidget {
  const ModerationContent({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ModerationBloc, ModerationState>(
      listener: (context, state) {
        if (state is ModerationActionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.message,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF059669),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.all(16),
            ),
          );
        } else if (state is ModerationError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.message,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFFDC2626),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.all(16),
            ),
          );
        }
      },
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HEADER TRANG & NÚT LÀM MỚI ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Hàng chờ Kiểm duyệt Vi phạm",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Danh sách bình luận độc hại được AI phát hiện chờ quản trị viên xem xét và xử lý.",
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F2937),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: const BorderSide(color: Color(0xFF374151)),
                      ),
                    ),
                    onPressed: () {
                      BlocProvider.of<ModerationBloc>(
                        context,
                      ).add(FetchPendingWarnings());
                    },
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 16,
                      color: Color(0xFF60A5FA),
                    ),
                    label: const Text("Làm mới danh sách"),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // --- BẢNG DANH SÁCH HOẶC TRẠNG THÁI LOADING / TRỐNG ---
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1F2937)),
                  ),
                  child: _buildBodyContent(context, state),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBodyContent(BuildContext context, ModerationState state) {
    if (state is ModerationLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF60A5FA)),
      );
    } else if (state is ModerationLoaded) {
      if (state.warnings.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF059669),
                size: 48,
              ),
              SizedBox(height: 16),
              Text(
                "Tuyệt vời! Không còn bình luận nào chờ kiểm duyệt.",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: state.warnings.length,
        separatorBuilder: (context, index) =>
            const Divider(color: Color(0xFF1F2937), height: 24),
        itemBuilder: (context, index) {
          final warning = state.warnings[index];
          return _buildWarningRow(context, warning);
        },
      );
    } else if (state is ModerationError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Text(
            state.message,
            style: const TextStyle(color: Colors.redAccent, fontSize: 16),
          ),
        ),
      );
    }
    return const Center(
      child: Text("Đang tải dữ liệu...", style: TextStyle(color: Colors.white)),
    );
  }

  Widget _buildWarningRow(BuildContext context, WarningModel warning) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0F19),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon cảnh báo
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Colors.amber,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),

          // Thông tin chi tiết bình luận và AI
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "Tác giả: ${warning.author}",
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "Nhãn: ${warning.predictedLabel}",
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "Độ độc hại: ${(warning.toxicScore * 100).toStringAsFixed(1)}%",
                      style: const TextStyle(
                        color: Color(0xFF60A5FA),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  "\"${warning.content}\"",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Thời gian: ${warning.createdAt}  |  Mức ưu tiên: ${warning.priority}",
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // Nút thao tác Duyệt / Bỏ qua
          Row(
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Color(0xFFDC2626)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  BlocProvider.of<ModerationBloc>(context).add(
                    ResolveWarningEvent(
                      warningId: warning.warningId,
                      adminId: 1,
                      approve: false,
                      actionName: "DISMISS_WARNING",
                      notes: "Admin dismissed false positive warning.",
                    ),
                  );
                },
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text("Bỏ qua"),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  BlocProvider.of<ModerationBloc>(context).add(
                    ResolveWarningEvent(
                      warningId: warning.warningId,
                      adminId: 1,
                      approve: true,
                      actionName: "APPROVE_WARNING_AND_BLOCK",
                      notes: "Admin approved warning and locked user.",
                    ),
                  );
                },
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text("Duyệt & Phạt"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
