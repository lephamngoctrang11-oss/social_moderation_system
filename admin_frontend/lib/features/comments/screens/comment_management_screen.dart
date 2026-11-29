import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:flutter/material.dart';

class CommentManagementScreen extends StatefulWidget {
  final String token;
  const CommentManagementScreen({super.key, required this.token});
  @override
  State<CommentManagementScreen> createState() => _CommentManagementScreenState();
}

class _CommentManagementScreenState extends State<CommentManagementScreen> {
  late final AdminApi _api=AdminApi(token:widget.token);
  final _search=TextEditingController();
  List<Map<String,dynamic>> _comments=[];
  String _status='all',_label='all';bool _loading=true;String? _error;
  int _offset=0,_total=0;static const _pageSize=25;
  @override void initState(){super.initState();_load();}
  @override void dispose(){_search.dispose();super.dispose();}
  Future<void> _load()async{setState(()=>_loading=true);try{final d=await _api.getComments(search:_search.text,moderationStatus:_status,label:_label,offset:_offset,limit:_pageSize);if(mounted)setState((){_comments=(d['comments'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_total=(d['total'] as num?)?.toInt()??0;});_error=null;}catch(e){if(mounted)setState(()=>_error=_api.errorText(e));}if(mounted)setState(()=>_loading=false);}

  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Tra cứu nội dung và kết quả phân tích AI',style:TextStyle(color:Color(0xFF9CA3AF))),const SizedBox(height:18),
    Wrap(spacing:12,runSpacing:10,children:[
      SizedBox(width:310,child:TextField(controller:_search,onSubmitted:(_){_offset=0;_load();},style:const TextStyle(color:Colors.white),decoration:InputDecoration(hintText:'Nội dung, người dùng hoặc video',prefixIcon:const Icon(Icons.search),filled:true,fillColor:const Color(0xFF111827),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none)))),
      _filter('Trạng thái',_status,const {'all':'Tất cả','APPROVED':'Đã duyệt','PENDING':'Chờ xử lý','HIDDEN':'Đang ẩn'},(v){_status=v;_offset=0;_load();}),
      _filter('Nhãn AI',_label,const {'all':'Tất cả nhãn','CLEAN':'CLEAN','INSULT':'INSULT','BULLYING':'BULLYING','HATE_SPEECH':'HATE_SPEECH'},(v){_label=v;_offset=0;_load();}),
      IconButton.filledTonal(onPressed:_load,icon:const Icon(Icons.refresh),tooltip:'Làm mới'),
    ]),const SizedBox(height:16),
    Expanded(child:Container(decoration:BoxDecoration(color:const Color(0xFF111827),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF243044))),child:_loading?const Center(child:CircularProgressIndicator()):_error!=null?Center(child:Text(_error!,style:const TextStyle(color:Colors.redAccent))):_comments.isEmpty?const Center(child:Text('Không có bình luận phù hợp.',style:TextStyle(color:Color(0xFF9CA3AF)))):ListView.separated(padding:const EdgeInsets.all(12),itemCount:_comments.length,separatorBuilder:(_,__)=>const Divider(color:Color(0xFF253044)),itemBuilder:(_,i)=>_row(_comments[i])))),
    Padding(padding:const EdgeInsets.only(top:8),child:Row(mainAxisAlignment:MainAxisAlignment.end,children:[Text('${_total==0?0:_offset+1}–${(_offset+_comments.length).clamp(0,_total)} / $_total bình luận',style:const TextStyle(color:Color(0xFF94A3B8))),const SizedBox(width:10),IconButton(onPressed:_offset==0||_loading?null:(){_offset-=_pageSize;_load();},icon:const Icon(Icons.chevron_left),tooltip:'Trang trước'),IconButton(onPressed:_offset+_pageSize>=_total||_loading?null:(){_offset+=_pageSize;_load();},icon:const Icon(Icons.chevron_right),tooltip:'Trang sau')])),
    const Padding(padding:EdgeInsets.only(top:10),child:Text('Cảnh báo AI đang chờ phải được xử lý tại mục Hàng chờ kiểm duyệt để ghi nhận vi phạm và cập nhật rủi ro nhất quán.',style:TextStyle(color:Color(0xFF94A3B8),fontSize:12))),
  ]));

  Widget _filter(String label,String current,Map<String,String> options,ValueChanged<String> onChanged)=>SizedBox(width:175,child:DropdownButtonFormField<String>(value:current,dropdownColor:const Color(0xFF111827),style:const TextStyle(color:Colors.white),decoration:InputDecoration(labelText:label,labelStyle:const TextStyle(color:Color(0xFF94A3B8)),filled:true,fillColor:const Color(0xFF111827),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none)),items:options.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v!=null)onChanged(v);}));
  Widget _row(Map<String,dynamic> c){final flagged=c['is_flagged']==true;final status=(c['moderation_status']??'').toString();return ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:7),leading:CircleAvatar(backgroundColor:flagged?const Color(0xFF3F1D26):const Color(0xFF1E293B),child:Icon(flagged?Icons.warning_amber_rounded:Icons.forum_outlined,color:flagged?const Color(0xFFF87171):const Color(0xFF93C5FD))),title:Text((c['content']??'').toString(),maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white)),subtitle:Padding(padding:const EdgeInsets.only(top:6),child:Wrap(spacing:8,runSpacing:5,children:[Text('@${c['author_username']} · ${c['video_title']}',style:const TextStyle(color:Color(0xFF94A3B8))),_pill(status,status=='APPROVED'?const Color(0xFF34D399):const Color(0xFFFBBF24)),_pill('${c['predicted_label']??'Chưa phân tích'} · ${( ((c['toxic_score'] as num?)?.toDouble()??0)*100).toStringAsFixed(1)}%',flagged?const Color(0xFFF87171):const Color(0xFF60A5FA)),if(c['parent_comment_id']!=null)_pill('Trả lời #${c['parent_comment_id']}',const Color(0xFFA78BFA))])),trailing:PopupMenuButton<String>(enabled:c['deleted_at']==null && !(flagged && status=='PENDING'),color:const Color(0xFF1F2937),icon:const Icon(Icons.more_vert,color:Colors.white70),onSelected:(v)=>_setStatus((c['comment_id'] as num).toInt(),v),itemBuilder:(_)=>[if(status!='HIDDEN')const PopupMenuItem(value:'HIDDEN',child:Text('Ẩn bình luận')),if(status=='HIDDEN')const PopupMenuItem(value:'APPROVED',child:Text('Khôi phục bình luận'))]));}
  Widget _pill(String text,Color color)=>Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),decoration:BoxDecoration(color:color.withOpacity(.12),borderRadius:BorderRadius.circular(16)),child:Text(text,style:TextStyle(color:color,fontSize:10,fontWeight:FontWeight.w700)));
  Future<void> _setStatus(int id,String status)async{final reason=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(backgroundColor:const Color(0xFF111827),title:Text(status=='HIDDEN'?'Ẩn bình luận':'Khôi phục bình luận',style:const TextStyle(color:Colors.white)),content:TextField(controller:reason,onChanged:(_)=>setState((){}),minLines:2,maxLines:4,style:const TextStyle(color:Colors.white),decoration:const InputDecoration(labelText:'Lý do quản trị (bắt buộc)',labelStyle:TextStyle(color:Color(0xFF94A3B8)))),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Hủy')),ElevatedButton(onPressed:()=>Navigator.pop(context,reason.text.trim().length>=3),child:const Text('Xác nhận'))]));if(ok==true){try{await _api.setCommentStatus(id,status,reason.text.trim());await _load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_api.errorText(e))));}}reason.dispose();}
}
