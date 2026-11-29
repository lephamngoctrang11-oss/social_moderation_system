import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:flutter/material.dart';

class UserManagementScreen extends StatefulWidget {
  final String token;
  final String role;
  const UserManagementScreen({super.key, required this.token, required this.role});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  late final AdminApi _api = AdminApi(token: widget.token);
  final _search = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  String _status = 'all';
  String _risk = 'all';
  int _offset = 0;
  int _total = 0;
  static const _pageSize = 25;
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _api.getUsers(
        search: _search.text,
        status: _status,
        riskLevel: _risk,
        offset: _offset,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _users = (result['users'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _total = (result['total'] as num?)?.toInt() ?? 0;
      });
    } catch (error) { if (mounted) setState(() => _error = _api.errorText(error)); }
    if (mounted) setState(() => _loading = false);
  }

  Color _statusColor(String value) => switch (value) {
    'banned' => const Color(0xFFF87171), 'restricted' => const Color(0xFFFBBF24),
    'warned' => const Color(0xFFF59E0B), _ => const Color(0xFF34D399),
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Tra cứu tài khoản và lịch sử rủi ro', style: TextStyle(color: Color(0xFF9CA3AF))),
      const SizedBox(height: 18),
      Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(width: 300, child: TextField(
          controller: _search, onSubmitted: (_) { _offset = 0; _load(); }, style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(hintText: 'Tên, email hoặc tên hiển thị', prefixIcon: const Icon(Icons.search), filled: true, fillColor: const Color(0xFF111827), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
        )),
        _filter('Trạng thái', _status, const {'all':'Tất cả','active':'Hoạt động','warned':'Cảnh cáo','restricted':'Hạn chế','banned':'Đã khóa'}, (v) { _status=v; _offset=0; _load(); }),
        _filter('Rủi ro', _risk, const {'all':'Mọi mức','LOW':'Thấp','MEDIUM':'Trung bình','HIGH':'Cao','CRITICAL':'Nghiêm trọng'}, (v) { _risk=v; _offset=0; _load(); }),
        IconButton.filledTonal(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Làm mới'),
      ]),
      const SizedBox(height: 18),
      Expanded(child: Container(
        decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF243044))),
        child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
          ? _message(_error!)
          : _users.isEmpty ? _message('Không tìm thấy tài khoản phù hợp.')
          : ListView.separated(padding: const EdgeInsets.all(12), itemCount: _users.length, separatorBuilder: (_, __) => const Divider(color: Color(0xFF253044)), itemBuilder: (_, i) => _userRow(_users[i])),
      )),
      _pager(),
    ]),
  );

  Widget _filter(String label, String current, Map<String,String> options, ValueChanged<String> onChanged) => SizedBox(
    width: 175,
    child: DropdownButtonFormField<String>(
      value: current, dropdownColor: const Color(0xFF111827), style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(labelText: label, labelStyle: const TextStyle(color: Color(0xFF94A3B8)), filled: true, fillColor: const Color(0xFF111827), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
      items: options.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(), onChanged: (v) { if (v != null) onChanged(v); },
    ),
  );

  Widget _userRow(Map<String,dynamic> user) {
    final status = (user['status'] ?? 'active').toString();
    final risk = (user['risk_level'] ?? 'LOW').toString();
    final displayName = (user['display_name'] ?? user['username'] ?? '?').toString();
    final initial = displayName.isEmpty ? '?' : displayName.substring(0, 1).toUpperCase();
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      leading: CircleAvatar(backgroundColor: const Color(0xFF263A52), child: Text(initial, style: const TextStyle(color: Colors.white))),
      title: Text('${user['display_name'] ?? user['username']}  @${user['username']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Wrap(spacing: 8, runSpacing: 6, children: [
        Text((user['email'] ?? 'Chưa có email').toString(), style: const TextStyle(color: Color(0xFF9CA3AF))),
        _badge(status, _statusColor(status)), _badge('Rủi ro $risk · ${user['risk_score'] ?? 0}', risk == 'HIGH' || risk == 'CRITICAL' ? const Color(0xFFF87171) : const Color(0xFF60A5FA)),
        Text('Điểm ${user['account_score'] ?? 0}', style: const TextStyle(color: Color(0xFFCBD5E1))),
      ])),
      trailing: IconButton(tooltip: 'Xem hồ sơ quản trị', icon: const Icon(Icons.open_in_new, color: Color(0xFF60A5FA)), onPressed: () => _showDetail((user['user_id'] as num).toInt())),
    );
  }

  Widget _badge(String label, Color color) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(20)), child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)));
  Widget _message(String text) => Center(child: Text(text, style: const TextStyle(color: Color(0xFFCBD5E1))));

  Widget _pager() {
    final first = _total == 0 ? 0 : _offset + 1;
    final last = (_offset + _users.length).clamp(0, _total);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Text('$first–$last / $_total tài khoản', style: const TextStyle(color: Color(0xFF94A3B8))),
        const SizedBox(width: 10),
        IconButton(onPressed: _offset == 0 || _loading ? null : () { _offset -= _pageSize; _load(); }, icon: const Icon(Icons.chevron_left), tooltip: 'Trang trước'),
        IconButton(onPressed: _offset + _pageSize >= _total || _loading ? null : () { _offset += _pageSize; _load(); }, icon: const Icon(Icons.chevron_right), tooltip: 'Trang sau'),
      ]),
    );
  }

  Future<void> _showDetail(int id) async {
    showDialog<void>(context: context, builder: (dialogContext) => Dialog(
      backgroundColor: const Color(0xFF111827), insetPadding: const EdgeInsets.all(28),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760, maxHeight: 760), child: FutureBuilder<Map<String,dynamic>>(
        future: _api.getUser(id), builder: (context, snapshot) {
          if (snapshot.hasError) return Padding(padding: const EdgeInsets.all(24), child: Text(_api.errorText(snapshot.error!), style: const TextStyle(color: Colors.redAccent)));
          if (!snapshot.hasData) return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
          final data=snapshot.data!; final user=Map<String,dynamic>.from(data['user'] as Map); final risk=data['risk'] as Map?;
          final actions=(data['actions'] as List? ?? []).cast<Map>(); final violations=(data['violations'] as List? ?? []).cast<Map>(); final comments=(data['recent_comments'] as List? ?? []).cast<Map>();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(24,20,12,10), child: Row(children: [Expanded(child: Text('${user['display_name']}  @${user['username']}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))), IconButton(onPressed: () => Navigator.pop(dialogContext), icon: const Icon(Icons.close, color: Colors.white70))])),
            Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 24), children: [
              Text('${user['email'] ?? 'Không có email'} · ${user['status']} · ${user['account_score']} điểm', style: const TextStyle(color: Color(0xFFCBD5E1))),
              const SizedBox(height: 10), Text('Rủi ro: ${risk?['risk_level'] ?? 'LOW'} (${risk?['risk_score'] ?? 0}) · Vi phạm đã xác nhận: ${risk?['total_violations'] ?? 0}', style: const TextStyle(color: Color(0xFFFBBF24))),
              const SizedBox(height: 18), const Text('Vi phạm đã xác nhận', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ...violations.map((v) => ListTile(dense: true, title: Text('${v['type']} · mức ${v['severity']}', style: const TextStyle(color: Color(0xFFFFA3A3))), subtitle: Text('${v['created_at']}', style: const TextStyle(color: Color(0xFF94A3B8))))),
              if (violations.isEmpty) const Text('Chưa có vi phạm được admin xác nhận.', style: TextStyle(color: Color(0xFF94A3B8))),
              const SizedBox(height: 12), const Text('Lịch sử xử lý', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ...actions.map((a) => ListTile(dense: true, title: Text('${a['action_type']}', style: const TextStyle(color: Colors.white)), subtitle: Text('${a['reason']}', style: const TextStyle(color: Color(0xFF94A3B8))))),
              const SizedBox(height: 12), const Text('Bình luận gần đây và kết quả AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ...comments.map((c) => ListTile(dense: true, title: Text('${c['content']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFCBD5E1))), subtitle: Text('${c['predicted_label'] ?? 'Chưa phân tích'} · toxic ${c['toxic_score'] ?? '-'} · ${c['moderation_status']}', style: const TextStyle(color: Color(0xFF94A3B8))))),
            ])),
            Padding(padding: const EdgeInsets.all(20), child: Wrap(spacing: 10, runSpacing: 8, children: [
              _actionButton(dialogContext,id,'WARNING','Cảnh cáo',const Color(0xFFFBBF24)),
              _actionButton(dialogContext,id,'RESTRICT_COMMENT','Hạn chế bình luận',const Color(0xFFFB923C)),
              if (widget.role == 'super_admin' && user['status'] != 'banned') _actionButton(dialogContext,id,'BAN_PERMANENT','Khóa tài khoản',const Color(0xFFF87171)),
              if (widget.role == 'super_admin' && user['status'] == 'banned') _actionButton(dialogContext,id,'UNBAN','Mở khóa',const Color(0xFF34D399)),
            ])),
          ]);
        },
      )),
    ));
  }

  Widget _actionButton(BuildContext dialogContext,int id,String action,String label,Color color) => OutlinedButton(
    onPressed: () async {
      final reason=await _askReason(action,label);
      if (reason==null || !mounted) return;
      try { await _api.applyUserAction(id,action,reason); if (dialogContext.mounted) Navigator.pop(dialogContext); await _load(); }
      catch(error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_api.errorText(error)))); }
    }, style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color.withOpacity(.65))), child: Text(label),
  );

  Future<String?> _askReason(String action,String label) async {
    final controller=TextEditingController();
    final result=await showDialog<String>(context: context,builder: (context)=>AlertDialog(
      backgroundColor: const Color(0xFF111827),title: Text(label,style: const TextStyle(color: Colors.white)),
      content: TextField(controller: controller,minLines: 2,maxLines: 5,style: const TextStyle(color: Colors.white),decoration: const InputDecoration(labelText:'Lý do xử lý (bắt buộc)',labelStyle:TextStyle(color:Color(0xFF94A3B8)))),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Hủy')),ElevatedButton(onPressed:(){if(controller.text.trim().length>=3)Navigator.pop(context,controller.text.trim());},child:const Text('Xác nhận'))],
    ));
    controller.dispose(); return result;
  }
}
