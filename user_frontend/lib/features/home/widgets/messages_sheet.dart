import 'package:flutter/material.dart';

import '../../../core/feed_api.dart';
import 'app_feedback.dart';

class MessagesSheet extends StatefulWidget {
  const MessagesSheet({
    super.key,
    required this.api,
    required this.token,
    this.video,
  });
  final FeedApi api;
  final String token;
  final Map<String, dynamic>? video;

  @override
  State<MessagesSheet> createState() => _MessagesSheetState();
}

class _MessagesSheetState extends State<MessagesSheet> {
  List<Map<String, dynamic>> _rows = [];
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
      final data = widget.video == null
          ? await widget.api.loadMessages(widget.token)
          : await widget.api.loadMessageContacts(widget.token);
      if (mounted)
        setState(() {
          _rows = data;
          _loading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = e.toString();
          _loading = false;
        });
    }
  }

  Future<void> _send(Map<String, dynamic> person) async {
    final video = widget.video;
    if (video == null) return;
    try {
      await widget.api.shareVideo(
        (video['video_id'] as num).toInt(),
        (person['user_id'] as num).toInt(),
        widget.token,
      );
      if (!mounted) return;
      showAppFeedback(
        context,
        'Đã chia sẻ video cho @${person['username']}.',
        tone: FeedbackTone.success,
      );
    } catch (e) {
      if (mounted)
        showAppFeedback(
          context,
          'Chia sẻ thất bại: $e',
          tone: FeedbackTone.error,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sharing = widget.video != null;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      sharing ? 'Gửi video cho bạn bè' : 'Tin nhắn',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
            if (sharing)
              ListTile(
                leading: const Icon(Icons.video_library_outlined),
                title: Text((widget.video!['title'] ?? 'Video').toString()),
                subtitle: const Text('Chọn người theo dõi để gửi video'),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text('Không tải được dữ liệu: $_error'))
                  : _rows.isEmpty
                  ? Center(
                      child: Text(
                        sharing
                            ? 'Bạn chưa theo dõi ai để gửi video.'
                            : 'Chưa có tin nhắn nào.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final row = _rows[i];
                        if (sharing)
                          return ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person_outline),
                            ),
                            title: Text(
                              (row['display_name'] ??
                                      row['username'] ??
                                      'Người dùng')
                                  .toString(),
                            ),
                            subtitle: Text('@${row['username'] ?? ''}'),
                            trailing: FilledButton(
                              onPressed: () => _send(row),
                              child: const Text('Gửi'),
                            ),
                          );
                        final sender = Map<String, dynamic>.from(
                          (row['sender'] as Map?) ?? const {},
                        );
                        final video = row['video'] as Map?;
                        return ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person_outline),
                          ),
                          title: Text(
                            (sender['display_name'] ??
                                    sender['username'] ??
                                    'Tin nhắn')
                                .toString(),
                          ),
                          subtitle: Text(
                            video == null
                                ? (row['message_text'] ?? '').toString()
                                : 'Đã chia sẻ: ${video['title'] ?? 'Video'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: video == null
                              ? null
                              : const Icon(Icons.play_circle_outline_rounded),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
