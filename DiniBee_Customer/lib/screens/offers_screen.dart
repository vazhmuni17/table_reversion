import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/repositories/offers_repository.dart';
import '../widgets/common_widgets.dart';

class OffersScreen extends StatefulWidget { const OffersScreen({super.key}); @override State<OffersScreen> createState()=>_OffersScreenState(); }
class _OffersScreenState extends State<OffersScreen> {
  final _repo=OffersRepository();
  late Future<List<CustomerOffer>> _future;
  final Set<String> _claimed=<String>{};
  @override void initState(){super.initState();_future=_repo.getActiveOffers();}
  void _refresh() {
    setState(() {
      _future = _repo.getActiveOffers();
    });
  }
  String _money(double v)=>v==v.roundToDouble()?v.toInt().toString():v.toStringAsFixed(2);
  String _date(DateTime? d)=>d==null?'':'Valid till ${d.toLocal().day.toString().padLeft(2,'0')}/${d.toLocal().month.toString().padLeft(2,'0')}/${d.toLocal().year}';
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Exclusive Offers'),actions:[IconButton(onPressed:_refresh,icon:const Icon(Icons.refresh_rounded,color:AppColors.goldDeep))]),
    body:ResponsiveBody(padding:const EdgeInsets.fromLTRB(16,8,16,0),child:Column(children:[
      Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF2A1C00),Color(0xFF4A3400)]),borderRadius:BorderRadius.circular(16)),child:const Row(children:[CircleAvatar(radius:24,backgroundColor:AppColors.gold,child:Icon(Icons.discount_rounded,color:Color(0xFF201700))),SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Save Big on Your Next Dining!',style:TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.w800)),SizedBox(height:3),Text('Live offers created by DiniBee Admin.',style:TextStyle(color:Color(0xFFDCD6CA),fontSize:11))]))])),
      const SizedBox(height:16),
      Expanded(child:FutureBuilder<List<CustomerOffer>>(future:_future,builder:(context,s){
        if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
        if(s.hasError)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Unable to load offers.'),const SizedBox(height:8),OutlinedButton(onPressed:_refresh,child:const Text('Retry'))]));
        final offers=s.data??const <CustomerOffer>[];
        if(offers.isEmpty)return const Center(child:Text('No active offers available.'));
        return RefreshIndicator(onRefresh:()async=>_refresh(),child:ListView.separated(padding:const EdgeInsets.only(bottom:24),itemCount:offers.length,separatorBuilder:(_,__)=>const SizedBox(height:14),itemBuilder:(context,i){
          final o=offers[i], claimed=_claimed.contains(o.code);
          return SurfaceCard(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:AppColors.gold.withValues(alpha:.12),borderRadius:BorderRadius.circular(8),border:Border.all(color:AppColors.gold.withValues(alpha:.4))),child:Text('${_money(o.discountPercent)}% OFF',style:const TextStyle(color:AppColors.goldDeep,fontWeight:FontWeight.w900,fontSize:12))),const Spacer(),Text(_date(o.effectiveUntil),style:Theme.of(context).textTheme.bodySmall?.copyWith(fontSize:10.5))]),
            const SizedBox(height:10),Text(o.title,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:4),
            Text('Minimum order ₹${_money(o.minimumAmount)} • Maximum discount ₹${_money(o.maximumDiscount)}${o.serviceType==null?'':' • ${o.serviceType}'}',style:Theme.of(context).textTheme.bodySmall),
            const SizedBox(height:14),Row(children:[Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),decoration:BoxDecoration(color:Theme.of(context).brightness==Brightness.dark?const Color(0xFF1E2125):const Color(0xFFF3F0E6),borderRadius:BorderRadius.circular(8),border:Border.all(color:AppColors.gold.withValues(alpha:.4))),child:Row(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.content_copy_rounded,size:14,color:AppColors.goldDeep),const SizedBox(width:6),Text(o.code,style:const TextStyle(fontFamily:'monospace',fontWeight:FontWeight.w800,fontSize:13))])),const Spacer(),ElevatedButton(onPressed:(){setState(()=>claimed?_claimed.remove(o.code):_claimed.add(o.code));showBookEatMessage(context,claimed?'Offer unselected.':'Offer selected. It will be validated by the backend at checkout.');},style:ElevatedButton.styleFrom(backgroundColor:claimed?AppColors.success:AppColors.gold,foregroundColor:claimed?Colors.white:const Color(0xFF201700),padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),minimumSize:const Size(0,36),tapTargetSize:MaterialTapTargetSize.shrinkWrap),child:Text(claimed?'SELECTED ✓':'CLAIM OFFER',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800)))])
          ]));
        }));
      }))
    ])),bottomNavigationBar:const BookEatBottomNavigation(currentIndex:2));
}
