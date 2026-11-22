import 'package:flutter/material.dart';

import '../../../core/auth_api.dart';
import '../../../core/feed_api.dart';
import 'app_feedback.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.api,
    required this.token,
    required this.onOpenVideo,
    required this.onOpenPoints,
    required this.onOpenNotifications,
    required this.onLogout,
  });

  final Map<String, dynamic> user;
  final FeedApi api;
  final String token;
  final ValueChanged<Map<String, dynamic>> onOpenVideo;
  final VoidCallback onOpenPoints;
  final VoidCallback onOpenNotifications;
  final VoidCallback onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic> _stats = const {};
  List<Map<String, dynamic>> _allUploaded = [];
  List<Map<String, dynamic>> _videos = [];
  bool _loading = true;
  bool _loadingVideos = false;
  String? _error;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.loadMyProfile(widget.token),
        widget.api.loadMyUploadedVideos(widget.token),
      ]);
      if (!mounted) return;
      final profileResult = results[0] as Map<String, dynamic>;
      final videoResult = results[1] as List<Map<String, dynamic>>;
      setState(() {
        _profile = Map<String, dynamic>.from(profileResult['user'] as Map);
        _stats = Map<String, dynamic>.from(profileResult['stats'] as Map);
        _allUploaded = videoResult;
        _loading = false;
      });
      await _loadTab(_tab);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadTab(int index) async {
    setState(() {
      _tab = index;
      _loadingVideos = true;
      _error = null;
    });
    try {
      List<Map<String, dynamic>> videos;
      if (index < 2) {
        videos = _allUploaded.where((video) {
          final isPublished = video['status'] == 'active';
          return index == 0 ? isPublished : !isPublished;
        }).toList();
      } else {
        videos = await widget.api.loadCollection(
          widget.token,
          index == 2 ? 'liked' : 'saved',
        );
      }
      if (!mounted) return;
      setState(() {
        _videos = videos;
        _error = null;
        _loadingVideos = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _videos = [];
        _error = error.toString();
        _loadingVideos = false;
      });
    }
  }

  Future<void> _removeFromCollection(Map<String, dynamic> video) async {
    final videoId = (video['video_id'] as num).toInt();
    try {
      if (_tab == 2) {
        await widget.api.setLike(videoId, widget.token, liked: false);
      } else {
        await widget.api.setSaved(videoId, widget.token, saved: false);
      }
      if (!mounted) return;
      setState(() => _videos.removeWhere((item) => item['video_id'] == videoId));
      showAppFeedback(
        context,
        _tab == 2 ? 'Đã bỏ thích video.' : 'Đã bỏ lưu video.',
        tone: FeedbackTone.success,
      );
    } catch (error) {
      if (mounted) showAppFeedback(context, 'Không cập nhật được video: $error', tone: FeedbackTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile ?? widget.user;
    final name = (profile['display_name'] ?? profile['username'] ?? 'Người dùng').toString();
    final username = (profile['username'] ?? '').toString();
    final avatar = (profile['avatar_url'] ?? '').toString();
    final avatarUrl = avatar.startsWith('http') ? avatar : '$apiBaseUrl$avatar';
    final width = MediaQuery.sizeOf(context).width;
    final contentWidth = width >= 1000 ? 900.0 : width;

    return ColoredBox(
      color: const Color(0xFFF8F8FA),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentWidth),
          child: Column(
            children: [
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null && _profile == null
                        ? _errorView()
                        : RefreshIndicator(
                            onRefresh: _loadProfile,
                            child: CustomScrollView(
                              slivers: [
                                SliverToBoxAdapter(child: _profileHeader(profile, name, username, avatarUrl)),
                                SliverToBoxAdapter(child: _tabs()),
                                if (_loadingVideos)
                                  const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
                                else if (_error != null)
                                  SliverFillRemaining(child: _inlineError())
                                else if (_videos.isEmpty)
                                  SliverFillRemaining(child: _emptyVideos())
                                else
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                                    sliver: SliverGrid.builder(
                                      itemCount: _videos.length,
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: width >= 800 ? 4 : width >= 560 ? 3 : 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 14,
                                        childAspectRatio: 0.72,
                                      ),
                                      itemBuilder: (context, index) => _videoCard(_videos[index]),
                                    ),
                                  ),
                              ],
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileHeader(Map<String, dynamic> profile, String name, String username, String avatarUrl) {
    final status = (profile['status'] ?? widget.user['status'] ?? 'active').toString();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: const Color(0xFFEEEDFF),
                backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                child: avatarUrl.isEmpty ? const Icon(Icons.person_outline_rounded, size: 42, color: Color(0xFF5145E5)) : null,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text('@$username', style: const TextStyle(color: Color(0xFF777985), fontSize: 14)),
                    if ((profile['email'] ?? widget.user['email'])?.toString().isNotEmpty == true) ...[
                      const SizedBox(height: 5),
                      Text((profile['email'] ?? widget.user['email']).toString(), style: const TextStyle(color: Color(0xFF777985), fontSize: 12)),
                    ],
                    if (status == 'warned' || status == 'banned') ...[
                      const SizedBox(height: 8),
                      _statusBadge(status),
                    ],
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Cài đặt',
                onPressed: _showSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _stat((_stats['videos_count'] ?? 0).toString(), 'Video'),
              _stat((_stats['likes_count'] ?? 0).toString(), 'Lượt thích'),
              _stat((_stats['views_count'] ?? 0).toString(), 'Lượt xem'),
              _stat((profile['account_score'] ?? 0).toString(), 'Điểm'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showSettings,
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Cài đặt tài khoản'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF32333A),
                side: const BorderSide(color: Color(0xFFE4E4EA)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Color(0xFF777985))),
          ],
        ),
      );

  Widget _statusBadge(String status) {
    final banned = status == 'banned';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: banned ? const Color(0xFFFFEFED) : const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        banned ? 'Tài khoản bị khóa' : 'Tài khoản đang bị cảnh báo',
        style: TextStyle(color: banned ? const Color(0xFFB42318) : const Color(0xFFB54708), fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _tabs() {
    const labels = ['Đã đăng', 'Ẩn / chờ duyệt', 'Đã thích', 'Đã lưu'];
    final counts = [
      _allUploaded.where((video) => video['status'] == 'active').length,
      _allUploaded.where((video) => video['status'] != 'active').length,
      null,
      null,
    ];
    return Container(
      margin: const EdgeInsets.only(top: 12),
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: List.generate(labels.length, (index) {
            final selected = _tab == index;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                selected: selected,
                label: Text(counts[index] == null ? labels[index] : '${labels[index]} (${counts[index]})'),
                onSelected: (_) => _loadTab(index),
                selectedColor: const Color(0xFFEEEDFF),
                backgroundColor: Colors.white,
                labelStyle: TextStyle(color: selected ? const Color(0xFF5145E5) : const Color(0xFF555762), fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                side: BorderSide(color: selected ? const Color(0xFFCECAFF) : const Color(0xFFE8E8EE)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _videoCard(Map<String, dynamic> video) {
    final cover = (video['thumbnail_url'] ?? '').toString();
    final url = cover.startsWith('http') ? cover : '$apiBaseUrl$cover';
    final likes = (video['likes_count'] as num? ?? 0).toInt();
    final views = (video['views_count'] as num? ?? 0).toInt();
    final status = (video['status'] ?? 'active').toString();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.onOpenVideo(video),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (cover.isNotEmpty)
                    Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _coverFallback())
                  else
                    _coverFallback(),
                  const Center(child: Icon(Icons.play_circle_outline_rounded, color: Colors.white, size: 42)),
                  if (status != 'active')
                    Positioned(
                      left: 7,
                      top: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0xD9000000), borderRadius: BorderRadius.circular(14)),
                        child: Text(
                          status == 'pending'
                              ? 'Chờ duyệt'
                              : status == 'flagged'
                                  ? 'Bị gắn cờ'
                                  : 'Đang ẩn',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  if (_tab == 2 || _tab == 3)
                    Positioned(
                      right: 5,
                      top: 5,
                      child: IconButton.filledTonal(
                        tooltip: _tab == 2 ? 'Bỏ thích' : 'Bỏ lưu',
                        onPressed: () => _removeFromCollection(video),
                        icon: Icon(_tab == 2 ? Icons.favorite_rounded : Icons.bookmark_rounded, size: 17, color: const Color(0xFF5145E5)),
                        style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.92), minimumSize: const Size(34, 34), padding: EdgeInsets.zero),
                      ),
                    ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Row(
                      children: [
                        const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 17),
                        Text(_formatCount(views), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 9),
                        const Icon(Icons.favorite_rounded, color: Colors.white, size: 13),
                        const SizedBox(width: 2),
                        Text(_formatCount(likes), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
              child: Text((video['title'] ?? 'Video').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.25, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverFallback() => Container(
        color: const Color(0xFF242431),
        child: const Center(child: Icon(Icons.movie_outlined, color: Colors.white54, size: 38)),
      );

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '$count';
  }

  Widget _emptyVideos() {
    final text = switch (_tab) {
      0 => 'Bạn chưa đăng video nào.',
      1 => 'Không có video ẩn hoặc chờ duyệt.',
      2 => 'Bạn chưa thích video nào.',
      _ => 'Bạn chưa lưu video nào.',
    };
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_tab == 0 ? Icons.video_library_outlined : Icons.grid_view_rounded, size: 44, color: const Color(0xFF999AA4)),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: Color(0xFF777985))),
        ],
      ),
    );
  }

  Widget _inlineError() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: Color(0xFFB42318), size: 38),
            const SizedBox(height: 8),
            const Text('Không tải được video hồ sơ.'),
            TextButton.icon(onPressed: () => _loadTab(_tab), icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
          ],
        ),
      );

  Widget _errorView() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: Color(0xFFB42318), size: 40),
            const SizedBox(height: 8),
            const Text('Không tải được hồ sơ.'),
            TextButton.icon(onPressed: _loadProfile, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
          ],
        ),
      );

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(title: Text('Cài đặt tài khoản', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
              ListTile(leading: const Icon(Icons.stars_outlined), title: const Text('Điểm & bình luận bị cảnh báo'), onTap: () { Navigator.pop(sheetContext); widget.onOpenPoints(); }),
              ListTile(leading: const Icon(Icons.notifications_outlined), title: const Text('Thông báo'), onTap: () { Navigator.pop(sheetContext); widget.onOpenNotifications(); }),
              const Divider(height: 8),
              ListTile(leading: const Icon(Icons.logout_rounded, color: Color(0xFFB42318)), title: const Text('Đăng xuất', style: TextStyle(color: Color(0xFFB42318))), onTap: () { Navigator.pop(sheetContext); widget.onLogout(); }),
            ],
          ),
        ),
      ),
    );
  }
}
