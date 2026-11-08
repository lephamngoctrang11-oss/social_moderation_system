import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/moderation_bloc.dart';
import '../bloc/moderation_event.dart';
import '../bloc/moderation_state.dart';

class ModerationScreen extends StatelessWidget {
  const ModerationScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Tự động fetch dữ liệu khi mở màn hình
    context.read<ModerationBloc>().add(FetchPendingWarnings());

    return Scaffold(
      appBar: AppBar(
        title: const Text("Hàng Chờ Kiểm Duyệt AI - Web Admin"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Làm mới danh sách",
            onPressed: () {
              context.read<ModerationBloc>().add(FetchPendingWarnings());
            },
          ),
        ],
      ),
      body: BlocConsumer<ModerationBloc, ModerationState>(
        listener: (context, state) {
          if (state is ModerationActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is ModerationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ModerationLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is ModerationLoaded) {
            if (state.warnings.isEmpty) {
              return const Center(
                child: Text(
                  "Tuyệt vời! Không có bình luận vi phạm nào cần kiểm duyệt.",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.warnings.length,
              itemBuilder: (context, index) {
                final w = state.warnings[index];
                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Tác giả: @${w.author}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent,
                              ),
                            ),
                            Chip(
                              label: Text(
                                "${w.predictedLabel} (${(w.toxicScore * 100).toStringAsFixed(1)}%)",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              backgroundColor: w.toxicScore > 0.8
                                  ? Colors.red
                                  : Colors.orange,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Text(
                            '"${w.content}"',
                            style: const TextStyle(
                              fontSize: 16,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.green,
                              ),
                              onPressed: () {
                                // Bỏ qua (False Positive) -> Từ chối cảnh cáo
                                context.read<ModerationBloc>().add(
                                  ResolveWarningEvent(
                                    warningId: w.warningId,
                                    approve: false,
                                    actionName: "REJECT_WARNING",
                                    adminId: 1, // ID của Admin hiện tại
                                  ),
                                );
                              },
                              icon: const Icon(Icons.check),
                              label: const Text("Bỏ qua (False Positive)"),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              onPressed: () {
                                // Xác nhận vi phạm & Khóa user
                                context.read<ModerationBloc>().add(
                                  ResolveWarningEvent(
                                    warningId: w.warningId,
                                    approve: true,
                                    actionName: "BLOCK_USER",
                                    adminId: 1,
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.block,
                                color: Colors.white,
                              ),
                              label: const Text(
                                "Xác nhận Vi phạm",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          } else if (state is ModerationError) {
            return Center(
              child: Text(
                state.message,
                style: const TextStyle(color: Colors.red),
              ),
            );
          }
          return const Center(child: Text("Đang khởi tạo giao diện..."));
        },
      ),
    );
  }
}
