import 'package:flutter/material.dart';

import '../../../core/feed_api.dart';
import 'app_feedback.dart';

class UserNotificationsSheet extends StatefulWidget {
  const UserNotificationsSheet({super.key, required this.api, required this.token});

  final FeedApi api;
  final String token;

  @override
  State<UserNotificationsSheet> createState() => _UserNotificationsSheetState();
}

class _UserNotificationsSheetState extends State<UserNotificationsSheet> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.api.loadNotifications(widget.token);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markRead(int id) async {
    try {
      await widget.api.markNotificationRead(id, widget.token);
      if (!mounted) return;
      setState(() {
        final index = _items.indexWhere((item) => item['notification_id'] == id);
        if (index >= 0) _items[index]['is_read'] = true;
      });
    } catch (error) {
      if (!mounted) return;
      _feedback('Không đánh dấu đã đọc được: $error', isError: true);
    }
  }

  void _feedback(String message, {bool isError = false}) {
    showAppFeedback(
      context,
      message,
      tone: isError ? FeedbackTone.error : FeedbackTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = _items.where((item) => item['is_read'] != true).length;
    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.72,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 14, 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEDFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.notifications_active_outlined, color: Color(0xFF5145E5)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Thông báo', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        Text('Cập nhật về hoạt động và kiểm duyệt', style: TextStyle(color: Color(0xFF777985), fontSize: 12)),
                      ],
                    ),
                  ),
                  if (unread > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFFFFF1E8), borderRadius: BorderRadius.circular(18)),
                      child: Text('$unread mới', style: const TextStyle(color: Color(0xFFC45A16), fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  IconButton(tooltip: 'Tải lại', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _errorView()
                      : _items.isEmpty
                          ? _emptyView()
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) => _notificationCard(_items[index]),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notificationCard(Map<String, dynamic> item) {
    final id = (item['notification_id'] as num).toInt();
    final isRead = item['is_read'] == true;
    return Material(
      color: isRead ? const Color(0xFFF8F8FA) : const Color(0xFFF1F0FF),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: isRead ? null : () => _markRead(id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isRead ? const Color(0xFFE8E8ED) : const Color(0xFFDFDCFF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isRead ? Icons.notifications_none_rounded : Icons.shield_outlined,
                  color: isRead ? const Color(0xFF777985) : const Color(0xFF5145E5),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((item['title'] ?? 'Thông báo').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 5),
                    Text((item['message'] ?? '').toString(), style: const TextStyle(height: 1.35, color: Color(0xFF555762), fontSize: 13)),
                    const SizedBox(height: 7),
                    Text(_formatDate(item['created_at']), style: const TextStyle(fontSize: 11, color: Color(0xFF8C8D97))),
                  ],
                ),
              ),
              if (!isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 5, left: 8),
                  decoration: const BoxDecoration(color: Color(0xFF5145E5), shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(Object? value) {
    if (value == null) return '';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    final local = parsed.toLocal();
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} · ${local.hour}:$minute';
  }

  Widget _emptyView() => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_off_outlined, size: 42, color: Color(0xFF9A9BA5)),
            SizedBox(height: 10),
            Text('Chưa có thông báo', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Các cập nhật mới sẽ xuất hiện ở đây.', style: TextStyle(color: Color(0xFF777985), fontSize: 12)),
          ],
        ),
      );

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 40, color: Color(0xFFB42318)),
              const SizedBox(height: 10),
              const Text('Không tải được thông báo', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF777985), fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh_rounded), label: const Text('Thử lại')),
            ],
          ),
        ),
      );
}
