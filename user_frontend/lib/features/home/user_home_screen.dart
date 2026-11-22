import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:video_player/video_player.dart';

import '../../core/auth_api.dart';
import '../../core/feed_api.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'widgets/comments_sheet.dart';
import 'widgets/account_points_sheet.dart';
import 'widgets/user_notifications_sheet.dart';
import 'widgets/profile_screen.dart';
import 'widgets/explore_screen.dart';
import 'widgets/messages_sheet.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({
    super.key,
    required this.user,
    required this.onLoginRequired,
    required this.onLogout,
  });

  final Map<String, dynamic>? user;
  final VoidCallback onLoginRequired;
  final VoidCallback onLogout;

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final _feedApi = FeedApi();
  final _pageController = PageController();
  final _searchController = TextEditingController();
  final List<_FeedPost> _posts = [];
  final Map<int, int> _likeCounts = {};
  final Map<int, int> _commentCounts = {};
  bool _loadingFeed = true;
  String? _feedError;
  bool _isProfile = false;
  bool _isExplore = false;
  bool _followingOnly = false;
  bool _loadingMore = false;
  String _exploreQuery = '';

  final Set<int> _liked = {};
  final Set<int> _saved = {};
  final Set<int> _followingIds = {};
  int _currentPost = 0;
  int _mobileTab = 0;
  DateTime _lastWheelAction = DateTime.fromMillisecondsSinceEpoch(0);
  Offset? _webDragStart;

  Map<String, dynamic> get _user => widget.user ?? const {};
  String? get _token => _user['access_token']?.toString();
  String get _displayName =>
      (_user['display_name'] ?? _user['username'] ?? 'Khách').toString();

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  Future<void> _loadFeed({bool followingOnly = false}) async {
    setState(() {
      _loadingFeed = true;
      _feedError = null;
    });
    try {
      final rows = _token == null
          ? await _feedApi.loadFeed()
          : followingOnly
          ? await _feedApi.loadFollowingFeed(_token!)
          : await _feedApi.loadRecommendations(_token!);
      if (!mounted) return;
      final posts = rows.map(_FeedPost.fromJson).toList();
      Map<String, dynamic>? interactions;
      if (_token != null) {
        try {
          interactions = await _feedApi.loadMyInteractions(_token!);
        } catch (_) {}
      }
      setState(() {
        _posts
          ..clear()
          ..addAll(posts);
        _likeCounts
          ..clear()
          ..addEntries(posts.map((p) => MapEntry(p.videoId, p.likes)));
        _commentCounts
          ..clear()
          ..addEntries(posts.map((p) => MapEntry(p.videoId, p.comments)));
        _liked
          ..clear()
          ..addAll(
            (interactions?['liked_video_ids'] as List<dynamic>? ?? []).map(
              (x) => (x as num).toInt(),
            ),
          );
        _saved
          ..clear()
          ..addAll(
            (interactions?['saved_video_ids'] as List<dynamic>? ?? []).map(
              (x) => (x as num).toInt(),
            ),
          );
        _followingIds
          ..clear()
          ..addAll(
            (interactions?['followed_user_ids'] as List<dynamic>? ?? []).map(
              (x) => (x as num).toInt(),
            ),
          );
        _currentPost = 0;
        _followingOnly = followingOnly;
        _isProfile = false;
        _isExplore = false;
      });
      if (posts.isNotEmpty && _token != null)
        _recordVideoView(posts.first.videoId);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _feedError =
            'Không tải được video. Kiểm tra backend rồi thử tải lại.',
      );
    } finally {
      if (mounted) setState(() => _loadingFeed = false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= 900 ? _buildWeb() : _buildMobile(),
    );
  }

  Widget _buildWeb() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FA),
      body: Column(
        children: [
          _webHeader(),
          const Divider(height: 1, color: Color(0xFFECECF0)),
          Expanded(
            child: Row(
              children: [
                SizedBox(width: 218, child: _webNavigation()),
                Expanded(
                  child: _isProfile
                      ? _profilePage()
                      : _isExplore
                      ? _explorePage()
                      : _webFeed(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _webHeader() {
    return SizedBox(
      height: 76,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Row(
          children: [
            const Icon(
              Icons.play_circle_fill_rounded,
              color: Color(0xFF5145E5),
              size: 34,
            ),
            const SizedBox(width: 10),
            const Text(
              'Social',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const Text(
              'Flow',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: Color(0xFF5145E5),
              ),
            ),
            const SizedBox(width: 46),
            const Text(
              'Dành cho bạn',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 24),
            TextButton(
              onPressed: () => _requireAuth(
                () =>
                    () => _loadFeed(followingOnly: true),
              ),
              child: const Text(
                'Đang theo dõi',
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 270,
              height: 42,
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _searchPublic,
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  contentPadding: EdgeInsets.zero,
                  filled: true,
                  fillColor: const Color(0xFFF1F1F4),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 18),
            _headerIcon(
              Icons.add_box_outlined,
              'Tải video',
              () => _requireAuth(_uploadInfo),
            ),
            _headerIcon(
              Icons.notifications_none_rounded,
              'Thông báo',
              () => _requireAuth(_showNotifications),
            ),
            const SizedBox(width: 8),
            if (widget.user == null)
              FilledButton(
                onPressed: widget.onLoginRequired,
                child: const Text('Đăng nhập'),
              )
            else
              PopupMenuButton<String>(
                tooltip: 'Tài khoản',
                onSelected: (value) {
                  if (value == 'logout') widget.onLogout();
                  if (value == 'profile') _showProfile();
                  if (value == 'settings') _showPoints();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'profile',
                    child: Text('Tài khoản của tôi'),
                  ),
                  PopupMenuItem(value: 'settings', child: Text('Cài đặt')),
                  PopupMenuDivider(),
                  PopupMenuItem(value: 'logout', child: Text('Đăng xuất')),
                ],
                child: Row(
                  children: [
                    _avatar(_user['avatar_url']?.toString(), radius: 18),
                    const SizedBox(width: 9),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 125),
                      child: Text(
                        _displayName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _headerIcon(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, color: const Color(0xFF31323A)),
    );
  }

  Widget _webNavigation() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _navButton(
            Icons.home_rounded,
            'Trang chủ',
            selected: !_isProfile && !_isExplore && !_followingOnly,
            onTap: _showHome,
          ),
          _navButton(
            Icons.explore_outlined,
            'Khám phá',
            selected: _isExplore,
            onTap: _showExplore,
          ),
          _navButton(
            Icons.people_outline_rounded,
            'Đang theo dõi',
            onTap: () => _requireAuth(() => _loadFeed(followingOnly: true)),
          ),
          _navButton(
            Icons.inbox_outlined,
            'Tin nhắn',
            onTap: () => _requireAuth(_showMessages),
          ),
          _navButton(
            Icons.person_outline_rounded,
            'Hồ sơ',
            selected: _isProfile,
            onTap: () => _requireAuth(_showProfile),
          ),
          const Spacer(),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Cộng đồng tích cực, an toàn hơn với kiểm duyệt AI.',
              style: TextStyle(
                color: Color(0xFF7A7C87),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navButton(
    IconData icon,
    String label, {
    bool selected = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEFEDFF) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected
                    ? const Color(0xFF5145E5)
                    : const Color(0xFF53545C),
                size: 23,
              ),
              const SizedBox(width: 13),
              Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF5145E5)
                      : const Color(0xFF35363D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _webFeed() {
    if (_loadingFeed || _feedError != null || _posts.isEmpty) {
      return _feedStatus(mobile: false);
    }
    final post = _posts[_currentPost];
    return Listener(
      onPointerSignal: _handleWebPointerSignal,
      onPointerDown: (event) {
        if (event.kind == PointerDeviceKind.mouse)
          _webDragStart = event.position;
      },
      onPointerUp: (event) {
        final start = _webDragStart;
        _webDragStart = null;
        if (start == null || event.kind != PointerDeviceKind.mouse) return;
        final delta = event.position.dy - start.dy;
        if (delta.abs() < 55) return;
        if (delta < 0) {
          _nextPost();
        } else {
          _previousPost();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final mediaWidth = (constraints.maxWidth * 0.48)
              .clamp(330.0, 500.0)
              .toDouble();
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: mediaWidth,
                          child: AspectRatio(
                            aspectRatio: 0.68,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: _media(post, mobile: false, active: true),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        _actionRail(_currentPost, post, compact: false),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: EdgeInsets.only(
                        left: (constraints.maxWidth - mediaWidth - 90) / 2,
                      ),
                      child: SizedBox(
                        width: mediaWidth,
                        child: _postDetails(post),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        '${_currentPost + 1} / ${_posts.length}',
                        style: const TextStyle(color: Color(0xFF777985)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleWebPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final now = DateTime.now();
    if (now.difference(_lastWheelAction).inMilliseconds < 480) return;
    _lastWheelAction = now;
    if (event.scrollDelta.dy > 0) {
      _nextPost();
    } else if (event.scrollDelta.dy < 0) {
      _previousPost();
    }
  }

  Widget _feedStatus({required bool mobile}) {
    final color = mobile ? Colors.white : const Color(0xFF444650);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_loadingFeed)
            const CircularProgressIndicator(color: Color(0xFF5145E5))
          else ...[
            Icon(
              _feedError == null
                  ? Icons.video_library_outlined
                  : Icons.wifi_off_rounded,
              size: 42,
              color: color,
            ),
            const SizedBox(height: 12),
            Text(
              _feedError ?? 'Chưa có video công khai.',
              style: TextStyle(color: color),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _loadFeed, child: const Text('Tải lại')),
          ],
        ],
      ),
    );
  }

  Widget _buildMobile() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (!_isProfile && !_isExplore) _mobileHeader(),
            Expanded(
              child: _isProfile
                  ? _profilePage()
                  : _isExplore
                  ? _explorePage()
                  : _loadingFeed || _feedError != null || _posts.isEmpty
                  ? _feedStatus(mobile: true)
                  : PageView.builder(
                      controller: _pageController,
                      scrollDirection: Axis.vertical,
                      itemCount: _posts.length,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        final post = _posts[index];
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            _media(
                              post,
                              mobile: true,
                              active: index == _currentPost,
                            ),
                            Positioned(
                              right: 10,
                              bottom: 28,
                              child: _actionRail(index, post, compact: true),
                            ),
                            Positioned(
                              left: 16,
                              right: 82,
                              bottom: 20,
                              child: _mobileCaption(post),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            _mobileBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _mobileHeader() {
    return SizedBox(
      height: 54,
      child: Row(
        children: [
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () =>
                widget.user == null ? widget.onLoginRequired() : _showProfile(),
            child: _avatar(_user['avatar_url']?.toString(), radius: 17),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => _requireAuth(() => _loadFeed(followingOnly: true)),
            child: const Text(
              'Đang theo dõi',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          const Text('│', style: TextStyle(color: Colors.white38)),
          TextButton(
            onPressed: () => _loadFeed(),
            child: const Text(
              'Dành cho bạn',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () => _requireAuth(_showNotifications),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _mobileBottomNav() {
    const labels = ['Trang chủ', 'Khám phá', 'Đăng', 'Hộp thư', 'Hồ sơ'];
    const icons = [
      Icons.home_rounded,
      Icons.search_rounded,
      Icons.add_box_rounded,
      Icons.inbox_outlined,
      Icons.person_outline_rounded,
    ];
    return Container(
      height: 66,
      color: const Color(0xFF09090B),
      child: Row(
        children: List.generate(labels.length, (index) {
          final selected = _mobileTab == index;
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _mobileTab = index;
                  _isProfile = false;
                  _isExplore = false;
                });
                if (index == 2) _requireAuth(_uploadInfo);
                if (index == 3) _requireAuth(_showMessages);
                if (index == 4) _requireAuth(_showProfile);
                if (index == 1) _showExplore();
                if (index == 0 && _followingOnly) _loadFeed();
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icons[index],
                    size: index == 2 ? 28 : 23,
                    color: selected ? Colors.white : Colors.white60,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    labels[index],
                    style: TextStyle(
                      fontSize: 10,
                      color: selected ? Colors.white : Colors.white60,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _media(_FeedPost post, {required bool mobile, required bool active}) {
    if (post.videoUrl != null && post.videoUrl!.isNotEmpty) {
      return _PlayableVideo(
        key: ValueKey(post.videoId),
        url: _url(post.videoUrl!),
        thumbnailUrl: post.thumbnailUrl == null
            ? null
            : _url(post.thumbnailUrl!),
        active: active,
        onDoubleTap: () => _likeFromDoubleTap(post),
      );
    }
    return GestureDetector(
      onDoubleTap: () => _likeFromDoubleTap(post),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (post.thumbnailUrl != null)
            Image.network(
              _url(post.thumbnailUrl!),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => _videoPlaceholder(),
            )
          else
            _videoPlaceholder(),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.05),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.52),
                ],
                stops: const [0, 0.52, 1],
              ),
            ),
          ),
          if (mobile)
            const Positioned(top: 10, left: 10, child: _PreviewBadge())
          else
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'CHƯA CÓ video_url · ĐANG HIỆN ẢNH BÌA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          const Center(
            child: Icon(Icons.image_outlined, color: Colors.white70, size: 42),
          ),
        ],
      ),
    );
  }

  Widget _videoPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF343044), Color(0xFF171720)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.movie_outlined, size: 58, color: Colors.white54),
      ),
    );
  }

  Widget _postDetails(_FeedPost post) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatar(post.avatar, radius: 22),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      post.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '@${post.username}',
                    style: const TextStyle(
                      color: Color(0xFF777985),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () => _toggleFollow(post.ownerId),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(82, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(
                      _followingIds.contains(post.ownerId)
                          ? 'Đang theo dõi'
                          : 'Theo dõi',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                post.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              if ((post.description ?? '').isNotEmpty)
                Text(
                  post.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.visibility_outlined, size: 15),
                  const SizedBox(width: 3),
                  Text(
                    '${post.views} lượt xem',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF777985),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mobileCaption(_FeedPost post) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '@${post.username}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: () => _toggleFollow(post.ownerId),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
                minimumSize: const Size(80, 30),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                _followingIds.contains(post.ownerId)
                    ? 'Đang theo dõi'
                    : 'Theo dõi',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          post.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        if ((post.description ?? '').isNotEmpty)
          Text(
            post.description!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        const SizedBox(height: 4),
        Text(
          '${post.views} lượt xem · ${post.videoUrl == null ? 'Ảnh bìa' : 'Video'}',
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }

  Widget _actionRail(int index, _FeedPost post, {required bool compact}) {
    final liked = _liked.contains(post.videoId);
    final saved = _saved.contains(post.videoId);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _actionButton(
          icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          label: _compactCount(_likeCounts[post.videoId] ?? post.likes),
          color: liked ? const Color(0xFFFF3B69) : null,
          compact: compact,
          onTap: () => _toggleLike(post),
        ),
        const SizedBox(height: 18),
        _actionButton(
          icon: Icons.mode_comment_rounded,
          label: _compactCount(_commentCounts[post.videoId] ?? post.comments),
          compact: compact,
          onTap: () => _showComments(post),
        ),
        const SizedBox(height: 18),
        _actionButton(
          icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          label: 'Lưu',
          compact: compact,
          onTap: () => _toggleSaved(post),
        ),
        const SizedBox(height: 18),
        _actionButton(
          icon: Icons.share_rounded,
          label: 'Chia sẻ',
          compact: compact,
          onTap: () => _shareVideo(post),
        ),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () => _requireAuth(
            () => _showPublicUser({
              'user_id': post.ownerId,
              'username': post.username,
              'display_name': post.displayName,
              'avatar_url': post.avatar,
            }),
          ),
          child: _avatar(post.avatar, radius: compact ? 19 : 22, border: true),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    Color? color,
    required bool compact,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        width: compact ? 54 : 64,
        child: Column(
          children: [
            Container(
              width: compact ? 46 : 52,
              height: compact ? 46 : 52,
              decoration: BoxDecoration(
                color: compact
                    ? Colors.black.withValues(alpha: 0.28)
                    : Colors.white,
                shape: BoxShape.circle,
                boxShadow: compact
                    ? null
                    : const [
                        BoxShadow(color: Color(0x10000000), blurRadius: 8),
                      ],
              ),
              child: Icon(
                icon,
                color:
                    color ?? (compact ? Colors.white : const Color(0xFF32333A)),
                size: compact ? 25 : 27,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: compact ? Colors.white : const Color(0xFF42434A),
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(String? path, {required double radius, bool border = false}) {
    final imageUrl = _url(path ?? '/uploads/avatars/avata1.jpg');
    return Container(
      padding: border ? const EdgeInsets.all(2) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: border
            ? const Border.fromBorderSide(
                BorderSide(color: Colors.white, width: 2),
              )
            : null,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFE9E7FF),
        backgroundImage: NetworkImage(imageUrl),
        onBackgroundImageError: (_, __) {},
        child: null,
      ),
    );
  }

  String _url(String path) {
    for (final origin in ['http://127.0.0.1:8000', 'http://localhost:8000']) {
      if (path.startsWith('$origin/'))
        return '$apiBaseUrl${path.substring(origin.length)}';
    }
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$apiBaseUrl$path';
  }

  String _compactCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000)
      return '${(count / 1000).toStringAsFixed(count >= 10000 ? 0 : 1)}K';
    return '$count';
  }

  void _previousPost() {
    final next = (_currentPost - 1 + _posts.length) % _posts.length;
    _onPageChanged(next);
  }

  void _nextPost() {
    final next = (_currentPost + 1) % _posts.length;
    _onPageChanged(next);
  }

  void _showNotice(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  void _requireAuth(VoidCallback action) {
    if (widget.user != null) {
      action();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng nhập để tiếp tục'),
        content: const Text(
          'Bạn có thể xem video và bình luận khi chưa đăng nhập. Để xem hồ sơ, thả tim, theo dõi hoặc đăng bình luận, hãy đăng nhập tài khoản.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onLoginRequired();
            },
            child: const Text('Đăng nhập'),
          ),
        ],
      ),
    );
  }

  void _uploadInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng video'),
        content: const Text(
          'Giao diện feed đã sẵn sàng. Phần tải video cần API upload và tệp video thật ở backend.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  void _showNotifications() {
    final token = _token;
    if (token == null) {
      _requireAuth(() {});
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => UserNotificationsSheet(api: _feedApi, token: token),
    );
  }

  void _showComments(_FeedPost post) {
    final token = _token;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => CommentsSheet(
        videoId: post.videoId,
        api: _feedApi,
        canComment: widget.user != null,
        token: token,
        currentUserId: (_user['user_id'] as num?)?.toInt(),
        onLoginRequired: widget.onLoginRequired,
        onCommentsCountChanged: (count) {
          if (mounted) setState(() => _commentCounts[post.videoId] = count);
        },
      ),
    );
  }

  void _showProfile() {
    if (widget.user == null || _token == null) {
      widget.onLoginRequired();
      return;
    }
    setState(() {
      _isProfile = true;
      _isExplore = false;
      _mobileTab = 4;
    });
  }

  void _showHome() {
    setState(() {
      _isProfile = false;
      _isExplore = false;
      _mobileTab = 0;
    });
    if (_followingOnly) _loadFeed();
  }

  void _showExplore() => setState(() {
    _isExplore = true;
    _isProfile = false;
    _mobileTab = 1;
  });

  Widget _profilePage() {
    final token = _token;
    if (token == null)
      return Center(
        child: FilledButton(
          onPressed: widget.onLoginRequired,
          child: const Text('Đăng nhập để xem hồ sơ'),
        ),
      );
    return ProfileScreen(
      user: _user,
      api: _feedApi,
      token: token,
      onOpenVideo: _showProfileVideo,
      onOpenPoints: _showPoints,
      onOpenNotifications: _showNotifications,
      onLogout: widget.onLogout,
    );
  }

  Widget _explorePage() => ExploreScreen(
    api: _feedApi,
    token: _token,
    initialQuery: _exploreQuery,
    onOpenVideo: _showProfileVideo,
    onOpenUser: _showPublicUser,
  );

  Future<void> _toggleFollow(int userId) async {
    final token = _token;
    if (token == null) {
      _requireAuth(() {});
      return;
    }
    final follow = !_followingIds.contains(userId);
    try {
      await _feedApi.followUser(userId, token, follow: follow);
      if (mounted)
        setState(() {
          if (follow) {
            _followingIds.add(userId);
          } else {
            _followingIds.remove(userId);
          }
        });
    } catch (error) {
      if (mounted) _showNotice('Không cập nhật được theo dõi: $error');
    }
  }

  Future<void> _toggleLike(_FeedPost post) async {
    final token = _token;
    if (token == null) {
      _requireAuth(() {});
      return;
    }
    final liked = !_liked.contains(post.videoId);
    try {
      final result = await _feedApi.setLike(post.videoId, token, liked: liked);
      if (!mounted) return;
      setState(() {
        if (liked) {
          _liked.add(post.videoId);
        } else {
          _liked.remove(post.videoId);
        }
        _likeCounts[post.videoId] =
            (result['likes_count'] as num? ?? post.likes).toInt();
      });
    } catch (error) {
      if (mounted) _showNotice('Không cập nhật được lượt thích: $error');
    }
  }

  Future<void> _toggleSaved(_FeedPost post) async {
    final token = _token;
    if (token == null) {
      _requireAuth(() {});
      return;
    }
    final saved = !_saved.contains(post.videoId);
    try {
      await _feedApi.setSaved(post.videoId, token, saved: saved);
      if (!mounted) return;
      setState(() {
        if (saved) {
          _saved.add(post.videoId);
        } else {
          _saved.remove(post.videoId);
        }
      });
      _showNotice(saved ? 'Đã lưu video.' : 'Đã bỏ lưu video.');
    } catch (error) {
      if (mounted) _showNotice('Không cập nhật được video đã lưu: $error');
    }
  }

  Future<void> _recordVideoView(int videoId) async {
    final token = _token;
    if (token == null) return;
    try {
      final data = await _feedApi.recordView(videoId, token);
      final count = (data['views_count'] as num?)?.toInt();
      if (count != null && mounted)
        setState(() {
          for (var i = 0; i < _posts.length; i++) {
            if (_posts[i].videoId == videoId)
              _posts[i] = _posts[i].withViews(count);
          }
        });
    } catch (_) {}
  }

  void _onPageChanged(int index) {
    setState(() => _currentPost = index);
    if (index >= 0 && index < _posts.length)
      _recordVideoView(_posts[index].videoId);
    if (!_followingOnly && index == _posts.length - 1)
      _loadNextRecommendationCycle();
  }

  Future<void> _loadNextRecommendationCycle() async {
    final token = _token;
    if (token == null || _loadingMore || _posts.isEmpty) return;
    _loadingMore = true;
    try {
      final rows = await _feedApi.loadRecommendations(token);
      if (!mounted || rows.isEmpty) return;
      final fresh = rows.map(_FeedPost.fromJson).toList();
      final known = _posts.map((post) => post.videoId).toSet();
      final newPosts = fresh
          .where((post) => !known.contains(post.videoId))
          .toList();
      if (newPosts.isEmpty) {
        setState(() {
          _posts
            ..clear()
            ..addAll(fresh);
          _currentPost = 0;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients) _pageController.jumpToPage(0);
        });
      } else {
        setState(() {
          _posts.addAll(newPosts);
          for (final post in newPosts) {
            _likeCounts[post.videoId] = post.likes;
            _commentCounts[post.videoId] = post.comments;
          }
        });
      }
    } catch (error) {
      debugPrint('Recommendation load failed: $error');
    } finally {
      _loadingMore = false;
    }
  }

  void _showMessages({Map<String, dynamic>? video}) {
    final token = _token;
    if (token == null) {
      _requireAuth(() {});
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => MessagesSheet(api: _feedApi, token: token, video: video),
    );
  }

  void _shareVideo(_FeedPost post) => _requireAuth(
    () => _showMessages(video: {'video_id': post.videoId, 'title': post.title}),
  );

  void _showPoints() {
    final token = _token;
    if (token == null) {
      _requireAuth(() {});
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AccountPointsSheet(
        api: _feedApi,
        token: token,
        onVideoCommentsCountChanged: (id, count) {
          if (mounted) setState(() => _commentCounts[id] = count);
        },
      ),
    );
  }

  Future<void> _searchPublic(String query) async {
    final term = query.trim();
    if (term.isEmpty) return;
    setState(() => _exploreQuery = term);
    _showExplore();
  }

  void _showProfileVideo(Map<String, dynamic> json) {
    final post = _FeedPost.fromJson(json);
    _recordVideoView(post.videoId);
    final screen = MediaQuery.sizeOf(context);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF111116),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: screen.height * .9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
              Flexible(
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _media(post, mobile: true, active: true),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if ((post.description ?? '').isNotEmpty)
                      Text(
                        post.description!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    Text(
                      '@${post.username}',
                      style: const TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPublicUser(Map<String, dynamic> user) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text((user['display_name'] ?? 'Người dùng').toString()),
        content: Text('@${user['username'] ?? 'user'}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _likeFromDoubleTap(_FeedPost post) {
    if (_liked.contains(post.videoId)) return;
    _toggleLike(post);
  }
}

class _FeedPost {
  const _FeedPost({
    required this.videoId,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.username,
    required this.displayName,
    required this.avatar,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.likes,
    required this.comments,
    required this.views,
  });

  factory _FeedPost.fromJson(Map<String, dynamic> json) {
    final owner = Map<String, dynamic>.from(
      (json['owner'] as Map?) ?? const {},
    );
    return _FeedPost(
      videoId: (json['video_id'] as num).toInt(),
      ownerId: (owner['user_id'] as num? ?? 0).toInt(),
      title: (json['title'] ?? 'Video').toString(),
      description: json['description']?.toString(),
      username: (owner['username'] ?? 'user').toString(),
      displayName: (owner['display_name'] ?? owner['username'] ?? 'Người dùng')
          .toString(),
      avatar: owner['avatar_url']?.toString(),
      videoUrl: json['video_url']?.toString(),
      thumbnailUrl: json['thumbnail_url']?.toString(),
      likes: (json['likes_count'] as num? ?? 0).toInt(),
      comments: (json['comments_count'] as num? ?? 0).toInt(),
      views: (json['views_count'] as num? ?? 0).toInt(),
    );
  }

  final int videoId;
  final int ownerId;
  final String title;
  final String? description;
  final String username;
  final String displayName;
  final String? avatar;
  final String? videoUrl;
  final String? thumbnailUrl;
  final int likes;
  final int comments;
  final int views;

  _FeedPost withViews(int value) => _FeedPost(
    videoId: videoId,
    ownerId: ownerId,
    title: title,
    description: description,
    username: username,
    displayName: displayName,
    avatar: avatar,
    videoUrl: videoUrl,
    thumbnailUrl: thumbnailUrl,
    likes: likes,
    comments: comments,
    views: value,
  );
}

class _PreviewBadge extends StatelessWidget {
  const _PreviewBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black54,
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Text(
      'ẢNH BÌA · CHƯA CÓ video_url',
      style: TextStyle(
        color: Colors.white,
        fontSize: 9,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _PlayableVideo extends StatefulWidget {
  const _PlayableVideo({
    super.key,
    required this.url,
    required this.thumbnailUrl,
    required this.active,
    required this.onDoubleTap,
  });

  final String url;
  final String? thumbnailUrl;
  final bool active;
  final VoidCallback onDoubleTap;

  @override
  State<_PlayableVideo> createState() => _PlayableVideoState();
}

class _PlayableVideoState extends State<_PlayableVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (kIsWeb) {
        await controller.setVolume(0);
      }

      if (widget.active) {
        await controller.play();
      }
      if (mounted) setState(() {});
    } catch (error, stackTrace) {
      debugPrint('Video URL: ${widget.url}');
      debugPrint('Lỗi khởi tạo video: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(covariant _PlayableVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active &&
        _controller?.value.isInitialized == true) {
      if (widget.active) {
        _controller!.play();
      } else {
        _controller!.pause();
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || controller == null || !controller.value.isInitialized) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (widget.thumbnailUrl != null)
            Image.network(
              widget.thumbnailUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) =>
                  const ColoredBox(color: Color(0xFF191820)),
            )
          else
            const ColoredBox(color: Color(0xFF191820)),
          Center(
            child: Icon(
              _failed
                  ? Icons.error_outline_rounded
                  : Icons.play_circle_outline_rounded,
              color: Colors.white70,
              size: 54,
            ),
          ),
          if (_failed)
            const Positioned(top: 10, left: 10, child: _PreviewBadge()),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: IgnorePointer(child: VideoPlayer(controller)),
            ),
          ),
        ),
        // A full-size opaque gesture layer receives clicks above the web video
        // element, which otherwise may consume pointer events itself.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: widget.onDoubleTap,
            onTap: () async {
              if (controller.value.isPlaying) {
                await controller.pause();
              } else {
                await controller.play();
              }
              if (mounted) setState(() {});
            },
          ),
        ),
        if (!controller.value.isPlaying)
          const IgnorePointer(
            child: Center(
              child: Icon(
                Icons.play_circle_outline_rounded,
                color: Colors.white70,
                size: 58,
              ),
            ),
          ),
      ],
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({
    required this.post,
    required this.api,
    required this.canComment,
    required this.onLoginRequired,
  });

  final _FeedPost post;
  final FeedApi api;
  final bool canComment;
  final VoidCallback onLoginRequired;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    try {
      final comments = await widget.api.loadComments(widget.post.videoId);
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Không tải được bình luận. Hãy thử lại.';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, bottom + 16),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.58,
          child: Column(
            children: [
              Text(
                '${_comments.length} bình luận',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(height: 22),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: TextButton(
                          onPressed: _loadComments,
                          child: Text(_error!),
                        ),
                      )
                    : _comments.isEmpty
                    ? const Center(child: Text('Chưa có bình luận.'))
                    : ListView.builder(
                        itemCount: _comments.length,
                        itemBuilder: (context, index) {
                          final item = _comments[index];
                          final author = Map<String, dynamic>.from(
                            (item['author'] as Map?) ?? const {},
                          );
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE9E7FF),
                              child: Icon(Icons.person_outline_rounded),
                            ),
                            title: Text(
                              (author['display_name'] ??
                                      author['username'] ??
                                      'Người dùng')
                                  .toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text((item['content'] ?? '').toString()),
                          );
                        },
                      ),
              ),
              if (widget.canComment)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(
                          hintText: 'Thêm bình luận...',
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        if (_controller.text.trim().isEmpty) return;
                        setState(
                          () => _comments.insert(0, {
                            'content': _controller.text.trim(),
                            'author': {'display_name': 'Bạn'},
                          }),
                        );
                        _controller.clear();
                      },
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Color(0xFF5145E5),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onLoginRequired();
                    },
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Đăng nhập để bình luận'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
