import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:flutter/material.dart';

class VideoManagementScreen extends StatefulWidget {
  final String token;
  const VideoManagementScreen({super.key, required this.token});
  @override
  State<VideoManagementScreen> createState() => _VideoManagementScreenState();
}

class _VideoManagementScreenState extends State<VideoManagementScreen> {
  late final AdminApi _api = AdminApi(token: widget.token);
  final _search = TextEditingController();
  List<Map<String,dynamic>> _videos=[];
  String _status='all'; bool _loading=true; String? _error;
  int _offset=0, _total=0;
  static const _pageSize=25;
  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){_search.dispose();super.dispose();}

  Future<void> _load() async {
    setState(()=>_loading=true); _error=null;
    try { final data=await _api.getVideos(search:_search.text,status:_status,offset:_offset,limit:_pageSize); if(mounted) setState((){_videos=(data['videos'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_total=(data['total'] as num?)?.toInt()??0;}); }
    catch(e){if(mounted)setState(()=>_error=_api.errorText(e));}
    if(mounted)setState(()=>_loading=false);
  }

  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Tra cứu nội dung mô phỏng và quản lý trạng thái hiển thị',style:TextStyle(color:Color(0xFF9CA3AF))),const SizedBox(height:18),
    Wrap(spacing:12,runSpacing:10,children:[
      SizedBox(width:320,child:TextField(controller:_search,onSubmitted:(_){_offset=0;_load();},style:const TextStyle(color:Colors.white),decoration:InputDecoration(hintText:'Tìm tiêu đề hoặc chủ video',prefixIcon:const Icon(Icons.search),filled:true,fillColor:const Color(0xFF111827),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none)))),
      SizedBox(width:190,child:DropdownButtonFormField<String>(value:_status,dropdownColor:const Color(0xFF111827),style:const TextStyle(color:Colors.white),decoration:InputDecoration(labelText:'Trạng thái',labelStyle:const TextStyle(color:Color(0xFF94A3B8)),filled:true,fillColor:const Color(0xFF111827),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none)),items:const [DropdownMenuItem(value:'all',child:Text('Tất cả')),DropdownMenuItem(value:'active',child:Text('Đang hiển thị')),DropdownMenuItem(value:'pending',child:Text('Chờ duyệt')),DropdownMenuItem(value:'flagged',child:Text('Bị gắn cờ')),DropdownMenuItem(value:'banned',child:Text('Đã ẩn/khóa'))],onChanged:(v){if(v!=null){_status=v;_offset=0;_load();}})),
      IconButton.filledTonal(onPressed:_load,icon:const Icon(Icons.refresh),tooltip:'Làm mới'),
    ]),const SizedBox(height:18),
    Expanded(child:Container(decoration:BoxDecoration(color:const Color(0xFF111827),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF243044))),child:_loading?const Center(child:CircularProgressIndicator()):_error!=null?Center(child:Text(_error!,style:const TextStyle(color:Colors.redAccent))):_videos.isEmpty?const Center(child:Text('Không có video phù hợp.',style:TextStyle(color:Color(0xFF9CA3AF)))):ListView.separated(padding:const EdgeInsets.all(12),itemCount:_videos.length,separatorBuilder:(_,__)=>const Divider(color:Color(0xFF253044)),itemBuilder:(_,i)=>_row(_videos[i])))),
    Padding(padding:const EdgeInsets.only(top:8),child:Row(mainAxisAlignment:MainAxisAlignment.end,children:[Text('${_total==0?0:_offset+1}–${(_offset+_videos.length).clamp(0,_total)} / $_total video',style:const TextStyle(color:Color(0xFF94A3B8))),const SizedBox(width:10),IconButton(onPressed:_offset==0||_loading?null:(){_offset-=_pageSize;_load();},icon:const Icon(Icons.chevron_left),tooltip:'Trang trước'),IconButton(onPressed:_offset+_pageSize>=_total||_loading?null:(){_offset+=_pageSize;_load();},icon:const Icon(Icons.chevron_right),tooltip:'Trang sau')])),
  ]));

  Widget _row(Map<String,dynamic> v){
    final status=(v['status']??'active').toString();
    return ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:6),leading:Container(width:46,height:46,decoration:BoxDecoration(color:const Color(0xFF24364D),borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.play_arrow_rounded,color:Color(0xFF93C5FD))),title:Text((v['title']??'Video #${v['video_id']}').toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),subtitle:Padding(padding:const EdgeInsets.only(top:6),child:Text('@${v['owner_username']} · ${v['views_count']} lượt xem · ${v['likes_count']} lượt thích · $status',style:const TextStyle(color:Color(0xFF9CA3AF)))),trailing:PopupMenuButton<String>(tooltip:'Đổi trạng thái',color:const Color(0xFF1F2937),icon:const Icon(Icons.more_horiz,color:Colors.white70),onSelected:(next)=>_changeStatus(v,next),itemBuilder:(_)=>const [PopupMenuItem(value:'active',child:Text('Hiển thị')),PopupMenuItem(value:'pending',child:Text('Chờ duyệt')),PopupMenuItem(value:'flagged',child:Text('Gắn cờ')),PopupMenuItem(value:'banned',child:Text('Ẩn video'))]));
  }

  Future<void> _changeStatus(Map<String,dynamic> video,String next) async {
    final reason=TextEditingController();
    final confirmed=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(backgroundColor:const Color(0xFF111827),title:Text('Cập nhật video #${video['video_id']}',style:const TextStyle(color:Colors.white)),content:TextField(controller:reason,minLines:2,maxLines:4,style:const TextStyle(color:Colors.white),decoration:const InputDecoration(labelText:'Lý do (bắt buộc)',labelStyle:TextStyle(color:Color(0xFF94A3B8)))),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Hủy')),ElevatedButton(onPressed:()=>Navigator.pop(context,reason.text.trim().length>=3),child:const Text('Lưu'))]));
    if(confirmed==true){try{await _api.setVideoStatus((video['video_id'] as num).toInt(),next,reason.text.trim());await _load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_api.errorText(e))));}}
    reason.dispose();
  }
}
