import 'package:flutter/material.dart';

import '../../../core/auth_api.dart';
import '../../../core/feed_api.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.api,
    required this.token,
    required this.initialQuery,
    required this.onOpenVideo,
    required this.onOpenUser,
  });
  final FeedApi api;
  final String? token;
  final String initialQuery;
  final ValueChanged<Map<String, dynamic>> onOpenVideo;
  final ValueChanged<Map<String, dynamic>> onOpenUser;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _videos = [];
  List<Map<String, dynamic>> _users = [];
  final Set<int> _following = {};
  bool _loading = false;
  String? _error;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialQuery;
    if (widget.token != null) _loadFollowed();
    if (widget.initialQuery.isNotEmpty)
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadFollowed() async {
    try {
      final data = await widget.api.loadMyInteractions(widget.token!);
      if (mounted)
        setState(
          () => _following.addAll(
            (data['followed_user_ids'] as List<dynamic>? ?? []).map(
              (id) => (id as num).toInt(),
            ),
          ),
        );
    } catch (_) {}
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.search(query);
      if (!mounted) return;
      setState(() {
        _videos = (data['videos'] as List<dynamic>? ?? [])
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        _users = (data['users'] as List<dynamic>? ?? [])
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = 'Không tìm kiếm được: $e';
          _loading = false;
        });
    }
  }

  Future<void> _toggleFollow(int id) async {
    final token = widget.token;
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập để theo dõi tài khoản.')),
      );
      return;
    }
    final follow = !_following.contains(id);
    try {
      await widget.api.followUser(id, token, follow: follow);
      if (mounted)
        setState(() {
          if (follow) {
            _following.add(id);
          } else {
            _following.remove(id);
          }
        });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không cập nhật được: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersTab = _tab == 1;
    final items = usersTab ? _users : _videos;
    return ColoredBox(
      color: const Color(0xFFF7F7FA),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _search(),
                        decoration: InputDecoration(
                          hintText: 'Tìm video hoặc tài khoản',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: _search, child: const Text('Tìm')),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Video'),
                      selected: _tab == 0,
                      onSelected: (_) => setState(() => _tab = 0),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Tài khoản'),
                      selected: _tab == 1,
                      onSelected: (_) => setState(() => _tab = 1),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : items.isEmpty
                    ? const Center(
                        child: Text(
                          'Nhập từ khóa để tìm video hoặc tài khoản.',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          if (usersTab) {
                            final id = (item['user_id'] as num).toInt();
                            final avatar = (item['avatar_url'] ?? '')
                                .toString();
                            final url = avatar.startsWith('http')
                                ? avatar
                                : '$apiBaseUrl$avatar';
                            return Card(
                              child: ListTile(
                                onTap: () => widget.onOpenUser(item),
                                leading: CircleAvatar(
                                  backgroundImage: avatar.isEmpty
                                      ? null
                                      : NetworkImage(url),
                                  child: avatar.isEmpty
                                      ? const Icon(Icons.person_outline)
                                      : null,
                                ),
                                title: Text(
                                  (item['display_name'] ?? '').toString(),
                                ),
                                subtitle: Text('@${item['username'] ?? ''}'),
                                trailing: widget.token == null
                                    ? null
                                    : OutlinedButton(
                                        onPressed: () => _toggleFollow(id),
                                        child: Text(
                                          _following.contains(id)
                                              ? 'Đang theo dõi'
                                              : 'Theo dõi',
                                        ),
                                      ),
                              ),
                            );
                          }
                          final owner = Map<String, dynamic>.from(
                            (item['owner'] as Map?) ?? const {},
                          );
                          final cover = (item['thumbnail_url'] ?? '')
                              .toString();
                          return Card(
                            child: ListTile(
                              onTap: () => widget.onOpenVideo(item),
                              leading: SizedBox(
                                width: 48,
                                height: 62,
                                child: cover.isEmpty
                                    ? const Icon(Icons.play_circle_outline)
                                    : Image.network(
                                        cover.startsWith('http')
                                            ? cover
                                            : '$apiBaseUrl$cover',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.movie_outlined),
                                      ),
                              ),
                              title: Text(
                                (item['title'] ?? 'Video').toString(),
                              ),
                              subtitle: Text('@${owner['username'] ?? 'user'}'),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
