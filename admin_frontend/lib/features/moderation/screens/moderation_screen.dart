import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/moderation_bloc.dart';
import '../bloc/moderation_event.dart';
import '../bloc/moderation_state.dart';
import '../models/warning_model.dart';

class ModerationContent extends StatelessWidget {
  final int adminId;
  final String role;
  final String token;
  const ModerationContent({super.key, required this.adminId, required this.role, required this.token});

  @override
  Widget build(BuildContext context) => BlocConsumer<ModerationBloc, ModerationState>(
    listener: (context, state) {
      if (state is ModerationActionSuccess || state is ModerationError) {
        final message = state is ModerationActionSuccess ? state.message : (state as ModerationError).message;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(message), behavior: SnackBarBehavior.floating,
          backgroundColor: state is ModerationError ? const Color(0xFF991B1B) : const Color(0xFF047857),
        ));
      }
    },
    builder: (context, state) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hàng chờ kiểm duyệt', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 5),
            Text('Xem bằng chứng AI, lịch sử rủi ro và ghi nhận quyết định của quản trị viên.', style: TextStyle(color: Color(0xFF9CA3AF))),
          ])),
          IconButton.filledTonal(onPressed: () => context.read<ModerationBloc>().add(FetchPendingWarnings()), icon: const Icon(Icons.refresh), tooltip: 'Làm mới'),
        ]),
        const SizedBox(height: 20),
        Expanded(child: Container(
          decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF243044))),
          child: _queueContent(context, state),
        )),
      ]),
    ),
  );

  Widget _queueContent(BuildContext context, ModerationState state) {
    if (state is ModerationLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is ModerationLoaded) {
      if (state.warnings.isEmpty) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.task_alt, color: Color(0xFF34D399), size: 48),
              SizedBox(height: 12),
              Text(
                'Không có cảnh báo đang chờ.',
                style: TextStyle(color: Color(0xFFCBD5E1)),
              ),
            ],
          ),
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(15),
        itemCount: state.warnings.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, index) => _warningCard(context, state.warnings[index]),
      );
    }
    if (state is ModerationError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            state.message,
            style: const TextStyle(color: Color(0xFFF87171)),
          ),
        ),
      );
    }
    return const Center(
      child: Text(
        'Đang tải dữ liệu…',
        style: TextStyle(color: Color(0xFF9CA3AF)),
      ),
    );
  }

  Widget _warningCard(BuildContext context, WarningModel item) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: const Color(0xFF0B0F19), borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFF263449))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 9, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        _pill('Ưu tiên ${item.priority}', const Color(0xFFFBBF24)),
        _pill(item.predictedLabel, const Color(0xFFF87171)),
        _pill('Toxic ${(item.toxicScore * 100).toStringAsFixed(1)}%', const Color(0xFF93C5FD)),
        _pill('Tin cậy ${(item.confidence * 100).toStringAsFixed(1)}%', const Color(0xFFA78BFA)),
        Text('@${item.author} · ${item.createdAt}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
      ]),
      const SizedBox(height: 13),
      Text(item.content, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4)),
      const SizedBox(height: 8),
      Text('Tài khoản #${item.userId} · trạng thái ${item.accountStatus} · ${item.accountScore} điểm${item.modelVersion.isEmpty ? '' : ' · model ${item.modelVersion}'}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
      const SizedBox(height: 14),
      Wrap(spacing: 9, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: () => _showDetails(context, item.warningId), icon: const Icon(Icons.manage_search), label: const Text('Chi tiết hồ sơ')),
        OutlinedButton.icon(onPressed: () => _decide(context, item, approve: false), style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFCBD5E1)), icon: const Icon(Icons.undo), label: const Text('Từ chối cảnh báo')),
        FilledButton.icon(onPressed: () => _decide(context, item, approve: true), icon: const Icon(Icons.gavel), label: const Text('Xác nhận vi phạm')),
      ]),
    ]),
  );

  Widget _pill(String text, Color color) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: color.withOpacity(.11), borderRadius: BorderRadius.circular(20)), child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11)));

  Future<void> _showDetails(BuildContext context, int id) async {
    final api = AdminApi(token: token);
    showDialog<void>(context: context, builder: (dialogContext) => Dialog(
      backgroundColor: const Color(0xFF111827), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720, maxHeight: 700), child: FutureBuilder<Map<String,dynamic>>(
        future: api.getWarning(id), builder: (context, snapshot) {
          if (snapshot.hasError) return Padding(padding: const EdgeInsets.all(24), child: Text(api.errorText(snapshot.error!), style: const TextStyle(color: Color(0xFFF87171))));
          if (!snapshot.hasData) return const SizedBox(height: 260, child: Center(child: CircularProgressIndicator()));
          final d=snapshot.data!; final ai=Map<String,dynamic>.from(d['ai'] as Map); final user=Map<String,dynamic>.from(d['user'] as Map); final risk=d['risk'] as Map?; final history=(d['confirmed_violations'] as List? ?? []);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(22,18,10,12), child: Row(children: [const Expanded(child: Text('Chi tiết kiểm duyệt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19))), IconButton(onPressed: ()=>Navigator.pop(dialogContext), icon: const Icon(Icons.close, color: Colors.white70))])),
            Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 24), children: [
              Text('Bình luận: ${(d['comment'] as Map)['content']}', style: const TextStyle(color: Colors.white, height: 1.5)), const SizedBox(height: 14),
              Text('AI: ${ai['predicted_label']} · toxic ${ai['toxic_score']} · confidence ${ai['confidence']} · model ${ai['model_version']}', style: const TextStyle(color: Color(0xFF93C5FD))),
              const SizedBox(height: 12), Text('Tài khoản: @${user['username']} · ${user['status']} · ${user['account_score']} điểm', style: const TextStyle(color: Color(0xFFCBD5E1))),
              Text('Điểm rủi ro: ${risk?['risk_score'] ?? 0} (${risk?['risk_level'] ?? 'LOW'}) · ${risk?['total_violations'] ?? 0} vi phạm đã xác nhận', style: const TextStyle(color: Color(0xFFFBBF24))),
              const SizedBox(height: 14), const Text('Lịch sử vi phạm đã xác nhận', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              if(history.isEmpty) const Text('Chưa có tiền sử vi phạm được admin xác nhận.', style: TextStyle(color: Color(0xFF94A3B8))),
              ...history.map((v)=>ListTile(dense:true,title:Text('${v['type']} · mức ${v['severity']}',style:const TextStyle(color:Color(0xFFFFA3A3))),subtitle:Text('${v['created_at']}',style:const TextStyle(color:Color(0xFF94A3B8))))),
            ])),
          ]);
        },
      )),
    ));
  }

  Future<void> _decide(BuildContext context, WarningModel item, {required bool approve}) async {
    final decision = await showDialog<_Decision>(context: context, builder: (dialogContext) {
      final reason = TextEditingController();
      String accountAction = 'NONE';
      return StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        backgroundColor: const Color(0xFF111827),
        title: Text(approve ? 'Xác nhận kết quả AI?' : 'Từ chối cảnh báo?', style: const TextStyle(color: Colors.white)),
        content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(approve ? 'Việc xác nhận sẽ ghi nhận vi phạm và cập nhật điểm rủi ro của tài khoản.' : 'Bình luận sẽ được khôi phục. Điểm AI đã trừ không tự động hoàn lại.', style: const TextStyle(color: Color(0xFFCBD5E1))),
          if (approve) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(value:accountAction,dropdownColor:const Color(0xFF1F2937),style:const TextStyle(color:Colors.white),decoration:const InputDecoration(labelText:'Biện pháp xử lý tài khoản',labelStyle:TextStyle(color:Color(0xFF94A3B8))),items:[const DropdownMenuItem(value:'NONE',child:Text('Chỉ ghi nhận vi phạm')),const DropdownMenuItem(value:'WARNING',child:Text('Cảnh cáo')),const DropdownMenuItem(value:'RESTRICT_COMMENT',child:Text('Hạn chế bình luận')),if(role=='super_admin')const DropdownMenuItem(value:'BAN_PERMANENT',child:Text('Khóa tài khoản'))],onChanged:(v){if(v!=null)setDialogState(()=>accountAction=v);}),
          ],
          const SizedBox(height:14), TextField(controller:reason,onChanged:(_)=>setDialogState((){}),minLines:2,maxLines:4,style:const TextStyle(color:Colors.white),decoration:const InputDecoration(labelText:'Lý do xử lý (bắt buộc)',labelStyle:TextStyle(color:Color(0xFF94A3B8)))),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(dialogContext),child:const Text('Hủy')),FilledButton(onPressed:reason.text.trim().length<3?null:()=>Navigator.pop(dialogContext,_Decision(approve:approve,reason:reason.text.trim(),action:approve?accountAction:'NONE')),child:Text(approve?'Ghi nhận':'Từ chối'))],
      ));
    });
    if (decision == null || !context.mounted) return;
    context.read<ModerationBloc>().add(ResolveWarningEvent(
      warningId:item.warningId, adminId:adminId, approve:decision.approve,
      actionName:decision.approve?'CONFIRM_VIOLATION':'REJECT_FALSE_POSITIVE',
      notes:decision.reason, accountAction:decision.action,
    ));
  }
}

class _Decision {
  final bool approve; final String reason; final String action;
  const _Decision({required this.approve,required this.reason,required this.action});
}
