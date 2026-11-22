import 'package:flutter/material.dart';

import '../../../core/feed_api.dart';
import 'app_feedback.dart';

class AccountPointsSheet extends StatefulWidget {
  const AccountPointsSheet({
    super.key,
    required this.api,
    required this.token,
    required this.onVideoCommentsCountChanged,
  });

  final FeedApi api;
  final String token;
  final void Function(int videoId, int count) onVideoCommentsCountChanged;

  @override
  State<AccountPointsSheet> createState() => _AccountPointsSheetState();
}

class _AccountPointsSheetState extends State<AccountPointsSheet> {
  Map<String, dynamic>? _points;
  List<Map<String, dynamic>> _flaggedComments = [];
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
      final results = await Future.wait([
        widget.api.loadMyPoints(widget.token),
        widget.api.loadFlaggedComments(widget.token),
      ]);
      if (!mounted) return;
      setState(() {
        _points = results[0] as Map<String, dynamic>;
        _flaggedComments = results[1] as List<Map<String, dynamic>>;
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

  Future<void> _deleteFlaggedComment(Map<String, dynamic> comment) async {
    final id = (comment['comment_id'] as num).toInt();
    final videoId = (comment['video_id'] as num).toInt();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa bình luận vi phạm?'),
        content: const Text(
          'Bình luận sẽ bị ẩn khỏi hệ thống. Điểm đã bị trừ do vi phạm sẽ không được hoàn lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Để lại'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa bình luận'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final count = await widget.api.deleteComment(id, widget.token);
      if (!mounted) return;
      setState(() => _flaggedComments.removeWhere((item) => item['comment_id'] == id));
      if (count != null) widget.onVideoCommentsCountChanged(videoId, count);
      showAppFeedback(
        context,
        'Đã xóa bình luận. Điểm vi phạm vẫn bị trừ, không được hoàn lại.',
        tone: FeedbackTone.warning,
      );
    } catch (error) {
      if (mounted) showAppFeedback(context, 'Không xóa được bình luận: $error', tone: FeedbackTone.error);
    }
  }

  String _violationLabel(String value) => switch (value) {
        'INSULT' => 'Xúc phạm',
        'BULLYING' => 'Bắt nạt',
        'HATE_SPEECH' => 'Ngôn từ thù ghét',
        _ => value,
      };

  @override
  Widget build(BuildContext context) {
    final score = (_points?['account_score'] as num?)?.toInt() ?? 0;
    final scoreLimit = (_points?['score_limit'] as num?)?.toInt() ?? 1000;
    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.86,
        decoration: const BoxDecoration(
          color: Color(0xFFF8F8FC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 18, 14),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFF5145E5)),
                  const SizedBox(width: 9),
                  const Expanded(child: Text('Điểm & kiểm duyệt', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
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
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _scoreCard(score, scoreLimit),
                            const SizedBox(height: 18),
                            const Text('Nhiệm vụ nhận điểm', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            const SizedBox(height: 10),
                            _taskCard(Icons.favorite_rounded, '+5', 'Thích video lần đầu', 'Bỏ thích rồi thích lại cùng video không nhận thêm điểm.'),
                            const SizedBox(height: 8),
                            _taskCard(Icons.chat_bubble_rounded, '+10', 'Bình luận tốt', 'Điểm được cộng khi AI duyệt bình luận.'),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Expanded(child: Text('Bình luận bị cảnh báo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                                Text('${_flaggedComments.length}', style: const TextStyle(color: Color(0xFF777985), fontWeight: FontWeight.w700)),
                              ],
                            ),
                            const SizedBox(height: 9),
                            if (_flaggedComments.isEmpty)
                              _emptyViolations()
                            else
                              ..._flaggedComments.map(_flaggedCommentCard),
                            const SizedBox(height: 12),
                            const Text('Lịch sử điểm', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            const SizedBox(height: 8),
                            ..._historyCards(),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreCard(int score, int limit) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF5145E5), Color(0xFF8175F5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x335145E5), blurRadius: 16, offset: Offset(0, 7))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ĐIỂM TÀI KHOẢN', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$score', style: const TextStyle(color: Colors.white, fontSize: 38, height: 1, fontWeight: FontWeight.w800)),
              Padding(padding: const EdgeInsets.only(left: 5, bottom: 3), child: Text('/ $limit điểm', style: const TextStyle(color: Colors.white70, fontSize: 13))),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: limit == 0 ? 0 : (score / limit).clamp(0, 1).toDouble(), minHeight: 7, backgroundColor: Colors.white30, valueColor: const AlwaysStoppedAnimation(Colors.white)),
          ),
          const SizedBox(height: 9),
          const Text('Điểm vi phạm đã trừ sẽ không được hoàn lại khi xóa bình luận.', style: TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _taskCard(IconData icon, String points, String title, String detail) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9E9F0))),
        child: Row(
          children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFEEEDFF), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: const Color(0xFF5145E5), size: 20)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 3), Text(detail, style: const TextStyle(fontSize: 11, color: Color(0xFF777985)))])),
            Text(points, style: const TextStyle(color: Color(0xFF16834A), fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
      );

  Widget _flaggedCommentCard(Map<String, dynamic> comment) {
    final pointsDelta = (comment['points_delta'] as num?)?.toInt() ?? 0;
    final status = (comment['moderation_status'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFF2D7D4))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFFFEFED), borderRadius: BorderRadius.circular(16)), child: Text(_violationLabel((comment['predicted_label'] ?? '').toString()), style: const TextStyle(color: Color(0xFFB42318), fontWeight: FontWeight.w700, fontSize: 11))),
              const Spacer(),
              Text('$pointsDelta điểm', style: const TextStyle(color: Color(0xFFB42318), fontWeight: FontWeight.w800, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          Text((comment['content'] ?? '').toString(), maxLines: 5, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.35)),
          const SizedBox(height: 7),
          Text('${comment['video_title'] ?? 'Video'} · ${status == 'APPROVED' ? 'Đã đăng sau xác nhận' : 'Đang bị ẩn'}', style: const TextStyle(fontSize: 11, color: Color(0xFF777985))),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _deleteFlaggedComment(comment),
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
              label: const Text('Xóa'),
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFB42318)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyViolations() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: const Row(children: [Icon(Icons.verified_user_outlined, color: Color(0xFF16834A)), SizedBox(width: 10), Expanded(child: Text('Chưa có bình luận nào bị AI cảnh báo.', style: TextStyle(color: Color(0xFF555762))))]),
      );

  List<Widget> _historyCards() {
    final history = (_points?['history'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .take(10)
        .toList();
    if (history.isEmpty) {
      return [
        const Text('Chưa có lịch sử cộng/trừ điểm.', style: TextStyle(color: Color(0xFF777985), fontSize: 12)),
      ];
    }
    return history.map((entry) {
      final delta = (entry['points_delta'] as num?)?.toInt() ?? 0;
      final isPositive = delta > 0;
      return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
          child: Row(
            children: [
              Icon(isPositive ? Icons.add_circle_outline_rounded : Icons.remove_circle_outline_rounded,
                  size: 19, color: isPositive ? const Color(0xFF16834A) : const Color(0xFFB42318)),
              const SizedBox(width: 9),
              Expanded(child: Text((entry['description'] ?? 'Thay đổi điểm').toString(), style: const TextStyle(fontSize: 12))),
              Text('${isPositive ? '+' : ''}$delta', style: TextStyle(fontWeight: FontWeight.w800, color: isPositive ? const Color(0xFF16834A) : const Color(0xFFB42318))),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _errorView() => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off_rounded, color: Color(0xFFB42318), size: 40), const SizedBox(height: 8), const Text('Không tải được điểm và bình luận.'), Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Color(0xFF777985))), TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Thử lại'))])));
}
