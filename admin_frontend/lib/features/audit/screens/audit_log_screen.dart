import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:flutter/material.dart';

class AuditLogScreen extends StatefulWidget {
  final String token;
  const AuditLogScreen({super.key, required this.token});
  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  late final AdminApi _api=AdminApi(token:widget.token);
  List<Map<String,dynamic>> _logs=[];bool _loading=true;String? _error;String _entity='all';int _offset=0,_total=0;static const _pageSize=50;
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{setState(()=>_loading=true);try{final data=await _api.getAuditLogs(targetEntity:_entity,offset:_offset,limit:_pageSize);final rows=(data['logs'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();if(mounted)setState((){_logs=rows;_total=(data['total'] as num?)?.toInt()??0;});}catch(e){if(mounted)setState(()=>_error=_api.errorText(e));}if(mounted)setState(()=>_loading=false);}
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Lịch sử quyết định và thao tác quản trị',style:TextStyle(color:Color(0xFF9CA3AF))),const SizedBox(height:18),
    Row(children:[SizedBox(width:220,child:DropdownButtonFormField<String>(value:_entity,dropdownColor:const Color(0xFF111827),style:const TextStyle(color:Colors.white),decoration:InputDecoration(labelText:'Loại đối tượng',labelStyle:const TextStyle(color:Color(0xFF94A3B8)),filled:true,fillColor:const Color(0xFF111827),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none)),items:const [DropdownMenuItem(value:'all',child:Text('Tất cả')),DropdownMenuItem(value:'WARNING',child:Text('Cảnh báo')),DropdownMenuItem(value:'USER',child:Text('Tài khoản')),DropdownMenuItem(value:'VIDEO',child:Text('Video')),DropdownMenuItem(value:'COMMENT',child:Text('Bình luận'))],onChanged:(v){if(v!=null){_entity=v;_offset=0;_load();}})),const SizedBox(width:10),IconButton.filledTonal(onPressed:_load,icon:const Icon(Icons.refresh),tooltip:'Làm mới')]),const SizedBox(height:16),
    Expanded(child:Container(decoration:BoxDecoration(color:const Color(0xFF111827),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF243044))),child:_loading?const Center(child:CircularProgressIndicator()):_error!=null?Center(child:Text(_error!,style:const TextStyle(color:Colors.redAccent))):_logs.isEmpty?const Center(child:Text('Chưa có nhật ký phù hợp.',style:TextStyle(color:Color(0xFF9CA3AF)))):ListView.separated(itemCount:_logs.length,padding:const EdgeInsets.all(12),separatorBuilder:(_,__)=>const Divider(color:Color(0xFF253044)),itemBuilder:(_,i)=>_row(_logs[i])))),
    Padding(padding:const EdgeInsets.only(top:8),child:Row(mainAxisAlignment:MainAxisAlignment.end,children:[Text('${_total==0?0:_offset+1}–${(_offset+_logs.length).clamp(0,_total)} / $_total bản ghi',style:const TextStyle(color:Color(0xFF94A3B8))),const SizedBox(width:10),IconButton(onPressed:_offset==0||_loading?null:(){_offset-=_pageSize;_load();},icon:const Icon(Icons.chevron_left),tooltip:'Trang trước'),IconButton(onPressed:_offset+_pageSize>=_total||_loading?null:(){_offset+=_pageSize;_load();},icon:const Icon(Icons.chevron_right),tooltip:'Trang sau')])),
  ]));
  Widget _row(Map<String,dynamic> row)=>ListTile(leading:const CircleAvatar(backgroundColor:Color(0xFF1E293B),child:Icon(Icons.receipt_long,color:Color(0xFF93C5FD))),title:Text('${row['action_name']} · ${row['target_entity']} #${row['target_id']}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),subtitle:Text('${row['admin_username']??'admin'} · ${row['timestamp']}\n${row['details']??''}',maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xFF9CA3AF))),isThreeLine:true);
}
