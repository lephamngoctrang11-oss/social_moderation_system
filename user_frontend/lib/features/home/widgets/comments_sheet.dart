import 'package:flutter/material.dart';

import '../../../core/auth_api.dart';
import '../../../core/feed_api.dart';
import 'app_feedback.dart';

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({
    super.key,
    required this.videoId,
    required this.api,
    required this.canComment,
    required this.token,
    required this.currentUserId,
    required this.onLoginRequired,
    required this.onCommentsCountChanged,
  });

  final int videoId;
  final FeedApi api;
  final bool canComment;
  final String? token;
  final int? currentUserId;
  final VoidCallback onLoginRequired;
  final ValueChanged<int> onCommentsCountChanged;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _controller = TextEditingController();
  final Set<int> _expandedReplies = {};
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  int? _replyRootComment;
  String? _replyToName;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final comments = await widget.api.loadComments(widget.videoId);
      if (!mounted) return;
      setState(() {
        _comments = comments;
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

  Future<void> _sendComment() async {
    final content = _controller.text.trim();
    final token = widget.token;
    if (content.isEmpty || token == null || _sending) return;
    setState(() => _sending = true);
    try {
      final result = await widget.api.createComment(
        videoId: widget.videoId,
        content: content,
        token: token,
        parentCommentId: _replyRootComment,
      );
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _replyRootComment = null;
        _replyToName = null;
      });

      final decision = (result['decision'] ?? 'APPROVED').toString();
      if (result['is_valid'] != true) {
        final analysis = Map<String, dynamic>.from(
          (result['analysis'] as Map?) ?? const {},
        );
        final label = (analysis['predicted_label'] ?? 'vi phạm').toString();
        final kind = switch (label) {
          'INSULT' => 'xúc phạm',
          'BULLYING' => 'bắt nạt',
          'HATE_SPEECH' => 'ngôn từ thù ghét',
          _ => label,
        };
        final canContinue = decision != 'BLACKLISTED';
        final accepted = canContinue
            ? await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      icon: const Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309), size: 34),
                      title: const Text('Bình luận cần được cân nhắc'),
                      content: Text(
                        'AI nhận diện nội dung $kind. Tài khoản bị trừ '
                        '${((result['account_score_delta'] as num?)?.abs() ?? 0).toInt()} điểm.\n\n'
                        'Bạn có muốn tiếp tục đăng bình luận này không? Nếu tiếp tục, bình luận sẽ được hiển thị và vi phạm vẫn được ghi nhận.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Không đăng'),
                        ),
                        FilledButton.icon(
                          onPressed: () => Navigator.pop(context, true),
                          icon: const Icon(Icons.send_rounded, size: 17),
                          label: const Text('Vẫn đăng'),
                        ),
                      ],
                    ),
                  ) ??
                  false
            : false;

        if (accepted) {
          final published = await widget.api.publishFlaggedComment(
            (result['comment_id'] as num).toInt(),
            token,
          );
          if (!mounted) return;
          final count = (published['comments_count'] as num?)?.toInt();
          if (count != null) widget.onCommentsCountChanged(count);
          _feedback(
            'Đã đăng bình luận. Thông tin vi phạm đã được gửi vào thông báo.',
            isWarning: true,
          );
        } else {
          _feedback(
            canContinue
                ? 'Bình luận đang được giữ ẩn. Cảnh báo đã được lưu trong thông báo.'
                : (result['message'] ?? 'Tài khoản bị khóa, không thể tiếp tục đăng.').toString(),
            isWarning: true,
          );
        }
        await _loadComments();
        return;
      }

      final count = (result['comments_count'] as num?)?.toInt();
      if (count != null) widget.onCommentsCountChanged(count);
      final earned = (result['points_earned'] as num? ?? 0).toInt();
      final score = (result['account_score'] as num? ?? 0).toInt();
      _feedback('Bình luận đã đăng · +$earned điểm · hiện có $score điểm.', isSuccess: true);
      await _loadComments();
    } catch (error) {
      if (mounted) _feedback('Không gửi được bình luận: $error', isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteComment(int commentId) async {
    final token = widget.token;
    if (token == null) return;
    try {
      final count = await widget.api.deleteComment(commentId, token);
      if (count != null) widget.onCommentsCountChanged(count);
      await _loadComments();
    } catch (error) {
      if (mounted) _feedback('Không xóa được bình luận: $error', isError: true);
    }
  }

  void _feedback(String message, {bool isSuccess = false, bool isWarning = false, bool isError = false}) {
    showAppFeedback(
      context,
      message,
      tone: isError
          ? FeedbackTone.error
          : isWarning
              ? FeedbackTone.warning
              : isSuccess
                  ? FeedbackTone.success
                  : FeedbackTone.neutral,
    );
  }

  List<Map<String, dynamic>> get _roots => _comments
      .where((comment) => comment['parent_comment_id'] == null)
      .toList(growable: false);

  List<Map<String, dynamic>> _replies(int rootId) => _comments.where((comment) {
        return (comment['parent_comment_id'] as num?)?.toInt() == rootId;
      }).toList(growable: false);

  void _replyTo(Map<String, dynamic> comment, {required int rootId}) {
    if (!widget.canComment) {
      Navigator.pop(context);
      widget.onLoginRequired();
      return;
    }
    final author = Map<String, dynamic>.from((comment['author'] as Map?) ?? const {});
    final username = (author['username'] ?? 'user').toString();
    final displayName = (author['display_name'] ?? username).toString();
    final mention = '@$username ';
    setState(() {
      _replyRootComment = rootId;
      _replyToName = displayName;
      _controller.value = TextEditingValue(
        text: mention,
        selection: TextSelection.collapsed(offset: mention.length),
      );
    });
  }

  Widget _commentTile(Map<String, dynamic> comment, {int? rootId}) {
    final isReply = rootId != null;
    final author = Map<String, dynamic>.from((comment['author'] as Map?) ?? const {});
    final authorId = (author['user_id'] as num?)?.toInt();
    final id = (comment['comment_id'] as num).toInt();
    final avatarUrl = (author['avatar_url'] ?? '').toString();
    final resolvedAvatarUrl = avatarUrl.startsWith('http')
        ? avatarUrl
        : '$apiBaseUrl$avatarUrl';
    return Padding(
      padding: EdgeInsets.only(left: isReply ? 34 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: isReply ? 16 : 19,
            backgroundColor: const Color(0xFFEEEDFF),
            backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(resolvedAvatarUrl) : null,
            child: avatarUrl.isEmpty ? const Icon(Icons.person_outline_rounded, size: 19) : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(13, 10, 12, 6),
              decoration: BoxDecoration(
                color: isReply ? const Color(0xFFF8F8FC) : const Color(0xFFF3F4F8),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (author['display_name'] ?? author['username'] ?? 'Người dùng').toString(),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF252632)),
                  ),
                  const SizedBox(height: 4),
                  _commentText((comment['content'] ?? '').toString()),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => _replyTo(comment, rootId: rootId ?? id),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 28)),
                        child: const Text('Trả lời', style: TextStyle(fontSize: 12)),
                      ),
                      if (widget.canComment && authorId == widget.currentUserId)
                        IconButton(
                          tooltip: 'Xóa bình luận',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _deleteComment(id),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentText(String content) {
    final match = RegExp(r'^(@[A-Za-z0-9_.-]+)(\s+)(.*)$', dotAll: true).firstMatch(content);
    if (match == null) return Text(content, style: const TextStyle(height: 1.35, fontSize: 13));
    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Color(0xFF30313A), height: 1.35, fontSize: 13),
        children: [
          TextSpan(text: match.group(1), style: const TextStyle(color: Color(0xFF5145E5), fontWeight: FontWeight.w700)),
          TextSpan(text: '${match.group(2)}${match.group(3)}'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, keyboardInset + 12),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Row(
                  children: [
                    const Icon(Icons.forum_outlined, color: Color(0xFF5145E5)),
                    const SizedBox(width: 10),
                    const Text('Bình luận', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFFEEEDFF), borderRadius: BorderRadius.circular(20)),
                      child: Text('${_comments.length}', style: const TextStyle(color: Color(0xFF5145E5), fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? _emptyState(Icons.cloud_off_rounded, 'Không tải được bình luận', _error!, onRetry: _loadComments)
                        : _roots.isEmpty
                            ? _emptyState(Icons.chat_bubble_outline_rounded, 'Chưa có bình luận', 'Hãy là người đầu tiên chia sẻ ý kiến.')
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                itemCount: _roots.length,
                                itemBuilder: (context, index) {
                                  final root = _roots[index];
                                  final rootId = (root['comment_id'] as num).toInt();
                                  final replies = _replies(rootId);
                                  const visibleReplyLimit = 2;
                                  final expanded = _expandedReplies.contains(rootId);
                                  final shown = expanded || replies.length <= visibleReplyLimit
                                      ? replies
                                      : replies.take(visibleReplyLimit).toList();
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Column(
                                      children: [
                                        _commentTile(root),
                                        for (final reply in shown) ...[
                                          const SizedBox(height: 8),
                                          _commentTile(reply, rootId: rootId),
                                        ],
                                        if (replies.length > visibleReplyLimit)
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: Padding(
                                              padding: const EdgeInsets.only(left: 68),
                                              child: TextButton.icon(
                                                onPressed: () => setState(() {
                                                  if (expanded) {
                                                    _expandedReplies.remove(rootId);
                                                  } else {
                                                    _expandedReplies.add(rootId);
                                                  }
                                                }),
                                                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, size: 18),
                                                label: Text(expanded ? 'Thu gọn' : 'Xem thêm ${replies.length - visibleReplyLimit} câu trả lời'),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
              ),
              if (widget.canComment)
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 6, 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F4F8),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E5EF)),
                  ),
                  child: Column(
                    children: [
                      if (_replyRootComment != null)
                        Row(
                          children: [
                            const Icon(Icons.reply_rounded, size: 16, color: Color(0xFF5145E5)),
                            const SizedBox(width: 6),
                            Expanded(child: Text('Đang trả lời $_replyToName', style: const TextStyle(fontSize: 12, color: Color(0xFF5145E5)))),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => setState(() {
                                _replyRootComment = null;
                                _replyToName = null;
                                _controller.clear();
                              }),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              maxLength: 5000,
                              minLines: 1,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Viết bình luận...',
                                border: InputBorder.none,
                                counterText: '',
                                isDense: true,
                              ),
                              onSubmitted: (_) => _sendComment(),
                            ),
                          ),
                          IconButton.filled(
                            tooltip: 'Gửi bình luận',
                            onPressed: _sending ? null : _sendComment,
                            icon: _sending
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.arrow_upward_rounded, size: 19),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: widget.onLoginRequired,
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Đăng nhập để bình luận'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(IconData icon, String title, String detail, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: const Color(0xFF9798A4)),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(detail, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF777985), fontSize: 12)),
            if (onRetry != null) TextButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}
