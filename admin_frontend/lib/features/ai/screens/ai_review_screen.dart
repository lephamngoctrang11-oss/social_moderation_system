import 'package:admin_frontend/core/network/admin_api.dart';
import 'package:flutter/material.dart';

class AiReviewScreen extends StatefulWidget {
  final String token;
  const AiReviewScreen({super.key, required this.token});
  @override
  State<AiReviewScreen> createState() => _AiReviewScreenState();
}

class _AiReviewScreenState extends State<AiReviewScreen> {
  late final AdminApi _api=AdminApi(token:widget.token);
  final _text=TextEditingController();
  Map<String,dynamic>? _status; Map<String,dynamic>? _result;
  bool _loadingStatus=true; bool _analyzing=false; String? _error;
  @override
  void initState(){super.initState();_loadStatus();}
  @override
  void dispose(){_text.dispose();super.dispose();}
  Future<void> _loadStatus() async {try{final s=await _api.getAiStatus();if(mounted)setState(()=>_status=s);}catch(e){if(mounted)setState(()=>_error=_api.errorText(e));}if(mounted)setState(()=>_loadingStatus=false);}
  Future<void> _analyze() async {
    if(_text.text.trim().isEmpty)return;
    setState(()=>_analyzing=true);_error=null;_result=null;
    try{final result=await _api.analyzeComment(_text.text.trim());if(mounted)setState(()=>_result=result);}
    catch(e){if(mounted)setState(()=>_error=_api.errorText(e));}
    if(mounted)setState(()=>_analyzing=false);
  }
  @override
  Widget build(BuildContext context)=>SingleChildScrollView(padding:const EdgeInsets.all(28),child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:980),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Phòng thử mô hình kiểm duyệt',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),const Text('Phân tích thử không lưu bình luận hay thay đổi điểm tài khoản. Dùng màn hình hàng chờ để xử lý nội dung thật.',style:TextStyle(color:Color(0xFF9CA3AF))),const SizedBox(height:22),
    _statusCard(),const SizedBox(height:20),
    Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:const Color(0xFF111827),borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFF263449))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Nội dung tiếng Việt',style:TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),const SizedBox(height:12),
      TextField(controller:_text,minLines:4,maxLines:8,maxLength:5000,style:const TextStyle(color:Colors.white),decoration:InputDecoration(hintText:'Nhập một câu để xem nhãn, độ tin cậy và toxic score…',hintStyle:const TextStyle(color:Color(0xFF64748B)),filled:true,fillColor:const Color(0xFF0B0F19),border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:const BorderSide(color:Color(0xFF263449))))),
      const SizedBox(height:10),FilledButton.icon(onPressed:_analyzing?null:_analyze,icon:_analyzing?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.psychology),label:Text(_analyzing?'Đang phân tích…':'Phân tích bằng AI')),
      if(_error!=null)...[const SizedBox(height:14),Text(_error!,style:const TextStyle(color:Color(0xFFF87171)))],
    ])),
    if(_result!=null)...[const SizedBox(height:20),_resultCard(_result!)],
    const SizedBox(height:18),const Text('Giới hạn: kết quả là dự đoán của mô hình, không phải kết luận vi phạm. Cần xem xét ngữ cảnh và dữ liệu đánh giá trước khi áp dụng chế tài.',style:TextStyle(color:Color(0xFF94A3B8),height:1.5)),
  ]))));

  Widget _statusCard(){
    if(_loadingStatus)return const LinearProgressIndicator();
    final ready=_status?['is_ready']==true;
    return Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:const Color(0xFF111827),borderRadius:BorderRadius.circular(14),border:Border.all(color:ready?const Color(0xFF14532D):const Color(0xFF7F1D1D))),child:Row(children:[Icon(ready?Icons.check_circle:Icons.error_outline,color:ready?const Color(0xFF34D399):const Color(0xFFF87171)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(ready?'Mô hình sẵn sàng':'Mô hình chưa sẵn sàng',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),Text('Artifact: ${_status?['model_version']??'không xác định'} · Ngưỡng gắn cờ: ${_status?['flag_threshold']??'-'}',style:const TextStyle(color:Color(0xFF9CA3AF)))])),Text((_status?['labels'] as List? ?? []).join(' · '),style:const TextStyle(color:Color(0xFF93C5FD),fontSize:11))]));
  }
  Widget _resultCard(Map<String,dynamic> result){
    final flagged=result['is_flagged']==true;final label=(result['predicted_label']??'UNKNOWN').toString();
    return Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:const Color(0xFF111827),borderRadius:BorderRadius.circular(16),border:Border.all(color:flagged?const Color(0xFF7F1D1D):const Color(0xFF14532D))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Icon(flagged?Icons.warning_amber_rounded:Icons.verified_outlined,color:flagged?const Color(0xFFF87171):const Color(0xFF34D399)),const SizedBox(width:10),Text(label,style:TextStyle(color:flagged?const Color(0xFFFCA5A5):const Color(0xFF6EE7B7),fontSize:20,fontWeight:FontWeight.bold)),const Spacer(),Text(flagged?'CẦN XEM XÉT':'KHÔNG GẮN CỜ',style:TextStyle(color:flagged?const Color(0xFFF87171):const Color(0xFF34D399),fontSize:11,fontWeight:FontWeight.bold,letterSpacing:1))]),const SizedBox(height:16),
      Wrap(spacing:28,runSpacing:12,children:[_metric('Toxic score',result['toxic_score']),_metric('Độ tin cậy',result['confidence']),_metric('Mức độ',result['severity'])]),
    ]));
  }
  Widget _metric(String label,dynamic value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Color(0xFF94A3B8),fontSize:12)),const SizedBox(height:4),Text(value is num && label!='Mức độ'?'${(value*100).toStringAsFixed(1)}%':'${value??'-'}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:17))]);
}
