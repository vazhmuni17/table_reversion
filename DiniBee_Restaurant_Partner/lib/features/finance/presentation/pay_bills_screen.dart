import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/network/api_config.dart';

/// Present from your existing Payments page, providing the logged-in owner's token and restaurant ID.
class PayBillsScreen extends StatefulWidget {
  const PayBillsScreen({super.key,required this.token,required this.restaurantId});
  final String token, restaurantId;
  @override State<PayBillsScreen> createState()=>_PayBillsScreenState();
}
class _PayBillsScreenState extends State<PayBillsScreen>{
  late final Dio api;
  final billNo=TextEditingController(),customerId=TextEditingController(),amount=TextEditingController();
  List<Map<String,dynamic>> bills=[];String? error;bool busy=false;String filter='All';
  final gold=const Color(0xFFE1B326);
  String get path=>'/owner/restaurants/${widget.restaurantId}/pay-bills';
  @override void initState(){super.initState();api=Dio(BaseOptions(baseUrl:ApiConfig.baseUrl,headers:{'Authorization':'Bearer ${widget.token}'}));load();}
  @override void dispose(){billNo.dispose();customerId.dispose();amount.dispose();api.close();super.dispose();}
  Future<void> load()async{try{final res=await api.get(path);if(mounted)setState(()=>bills=(res.data as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList());}catch(e){if(mounted)setState(()=>error=e.toString());}}
  Future<void> create()async{
    final money=double.tryParse(amount.text.trim());
    if(billNo.text.trim().isEmpty||money==null||money<=0||money>10000000){setState(()=>error='Enter a valid bill number and amount');return;}
    setState((){busy=true;error=null;});
    try{await api.post(path,data:{'restaurantId':widget.restaurantId,'customerId':customerId.text.trim().isEmpty?null:customerId.text.trim(),'billNumber':billNo.text.trim(),'amountPaise':(money*100).round()});billNo.clear();customerId.clear();amount.clear();await load();}
    catch(e){if(mounted)setState(()=>error=e.toString());}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> decision(String id,bool approve)async{
    setState((){busy=true;error=null;});
    try{await api.post('$path/$id/${approve?'verify':'reject'}',data:approve?null:{'reason':'Amount not verified'});await load();}
    catch(e){if(mounted)setState(()=>error=e.toString());}finally{if(mounted)setState(()=>busy=false);}
  }
  String status(Map<String,dynamic> b)=>(b['status']??'UNKNOWN').toString().toUpperCase();
  Color statusColor(String st){
    if(st=='PAID'||st=='APPROVED'||st=='READY_TO_PAY')return Colors.green;
    if(st=='REJECTED'||st=='FAILED')return Colors.red;
    return const Color(0xFFC58D00);
  }
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final visible=bills.where((b){final st=status(b);switch(filter){
      case 'Pending':return st=='PENDING_APPROVAL';
      case 'In Progress':return st=='PAYMENT_PENDING'||st=='PARTIALLY_PAID'||st=='READY_TO_PAY'||st=='APPROVED';
      case 'Paid':return st=='PAID';
      case 'Rejected':return st=='REJECTED'||st=='FAILED';
      default:return true;
    }}).toList();
    return Scaffold(
      appBar:AppBar(title:const Text('Bill Payments'),actions:[IconButton(onPressed:load,icon:const Icon(Icons.refresh))]),
      body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(16),children:[
        Text('Manage customer bills, approvals and payments',style:theme.textTheme.bodyMedium),
        const SizedBox(height:12),
        SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
          for(final item in ['All','Pending','In Progress','Paid','Rejected'])
            Padding(padding:const EdgeInsets.only(right:7),child:ChoiceChip(label:Text(item),selected:filter==item,selectedColor:const Color(0xFFFFDF75),onSelected:(_)=>setState(()=>filter=item))),
        ])),
        const SizedBox(height:16),
        if(error!=null)Padding(padding:const EdgeInsets.only(bottom:12),child:Text(error!,style:const TextStyle(color:Colors.red))),
        if(visible.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Center(child:Text('No bills in this category'))),
        for(final b in visible)Card(
          margin:const EdgeInsets.only(bottom:10),
          child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[
              const Icon(Icons.receipt_long,color:Color(0xFFDBA900)),const SizedBox(width:8),
              Expanded(child:Text('Bill ${b['bill_number']??'-'}',style:theme.textTheme.titleMedium)),
              Text('₹${((b['amount_paise'] is num ? b['amount_paise'] as num : num.tryParse('${b['amount_paise']}')??0)/100).toStringAsFixed(2)}',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
            ]),
            const SizedBox(height:8),
            Row(children:[Expanded(child:Text('${b['source']??'Restaurant Bill'}')),Text(status(b).replaceAll('_',' '),style:TextStyle(color:statusColor(status(b)),fontWeight:FontWeight.bold,fontSize:12))]),
            if(status(b)=='PENDING_APPROVAL')...[
              const Divider(height:24),
              Row(children:[
                Expanded(child:OutlinedButton(onPressed:busy?null:()=>decision('${b['id']}',false),child:const Text('Reject'))),
                const SizedBox(width:10),
                Expanded(child:FilledButton(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:Colors.black),onPressed:busy?null:()=>decision('${b['id']}',true),child:const Text('Verify & Approve'))),
              ]),
            ],
          ])),
        ),
        const SizedBox(height:14),
        ExpansionTile(title:const Text('Create Restaurant Bill'),leading:const Icon(Icons.add_circle_outline),children:[
          TextField(controller:billNo,decoration:const InputDecoration(labelText:'Bill number')),
          TextField(controller:customerId,decoration:const InputDecoration(labelText:'Customer UUID (optional)')),
          TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Total amount including tax (₹)')),
          const SizedBox(height:10),
          FilledButton(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:Colors.black),onPressed:busy?null:create,child:const Text('Create Bill')),
          const SizedBox(height:14),
        ]),
      ])),
    );
  }
}
