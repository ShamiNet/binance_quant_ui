import 'dart:async';
import 'package:flutter/material.dart';
import '../services/quant_api_service.dart';
import 'paper_five_panel.dart';
import 'paper_five_readiness.dart';
import 'paper_five_comparison_panel.dart';

class PaperFiveConnectedPanel extends StatefulWidget {
 final QuantApiService api;
 const PaperFiveConnectedPanel({super.key,required this.api});
 @override
 State<PaperFiveConnectedPanel> createState()=>_PaperFiveConnectedPanelState();
}
class _PaperFiveConnectedPanelState extends State<PaperFiveConnectedPanel> {
 Timer? timer;
 Map<String,dynamic>? data;
 String? error;
 bool busy=false;
 @override
 void initState(){super.initState();refresh();timer=Timer.periodic(const Duration(seconds:10),(_)=>refresh());}
 @override
 void dispose(){timer?.cancel();super.dispose();}
 Future<void> refresh([Map<String,dynamic>? settings])async{
  if(busy)return;
  setState(()=>busy=true);
  try{final result=await widget.api.paperTrial(fiveMinute:true,settings:settings);if(mounted)setState((){data=result;error=null;});}
  catch(e){if(mounted)setState(()=>error=e.toString());}
  finally{if(mounted)setState(()=>busy=false);}
 }
 double number(dynamic value)=>value is num?value.toDouble():0;
 @override
 Widget build(BuildContext context){
  final d=data;
  if(d==null)return Center(child:error!=null?Column(mainAxisSize:MainAxisSize.min,children:[Text(error!),TextButton(onPressed:()=>refresh(),child:const Text('إعادة المحاولة'))]):const CircularProgressIndicator());
  final stats=d['performance'] as Map? ?? {};
  final pos=d['position'] as Map?;
  final checked=DateTime.tryParse('${d['last_cycle']}');
  return SingleChildScrollView(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   if(busy)const LinearProgressIndicator(),
   if(error!=null)Text(error!,style:const TextStyle(color:Colors.red)),
   if(d['error']!=null)Text('${d['error']}',style:const TextStyle(color:Colors.orange)),
   if(checked==null)const Text('لم تكتمل أول دورة متابعة بعد؛ لا يوجد وقت فحص مؤكد.'),
   PaperFiveReadiness(data:d, failed:error!=null),
   PaperFiveComparisonPanel(api:widget.api),
   SwitchListTile(title:const Text('تنبيهات Telegram • تجربة 5 دقائق الحالية'),
    subtitle:const Text('اقتراب الشراء، اكتمال الشروط، والشراء/البيع الافتراضي والهدف والوقف.'),
    value:d['zone_alerts']==true,onChanged:busy?null:(v)=>refresh({'monitoring':d['monitoring']==true,'auto_paper':d['auto_paper']==true,'zone_alerts':v})),
   if(d['notification_error']!=null)Text('${d['notification_error']}',style:const TextStyle(color:Colors.orange)),
   AbsorbPointer(absorbing:busy,child:PaperFivePanel(
    isTrackingEnabled:d['monitoring']==true,isAutoTradeEnabled:d['auto_paper']==true,
    onTrackingChanged:(v)=>refresh({'monitoring':v,'auto_paper':d['auto_paper']==true}),
    onAutoTradeChanged:(v){if(d['monitoring']!=true && v){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('فعّل البحث والمتابعة أولًا.')));return;}refresh({'monitoring':d['monitoring']==true,'auto_paper':v});},
    onRefresh:()=>refresh(),availableBalance:number(d['cash']),portfolioValue:number(d['equity']),todayPnl:number(d['daily_pnl']),
    lastCheckUtc:checked??DateTime.fromMillisecondsSinceEpoch(0,isUtc:true),closedTrades:(stats['closed_trades'] as num? ?? 0).toInt(),
    winningTrades:(stats['wins'] as num? ?? 0).toInt(),netPnl:number(stats['realized_pnl']),totalFees:number(stats['fees']),
    coins:[for(final symbol in ['BTC/USDT','ETH/USDT','SOL/USDT'])CoinWatchStatus(symbol:symbol,statusText:'${(d['candidates'] as Map? ?? {})[symbol]?['status']??'waiting'}',
     reason:[...((d['candidates'] as Map? ?? {})[symbol]?['reasons'] as List? ?? []).map((r)=>'$r'),if((d['candidates'] as Map? ?? {})[symbol]?['block_reason']!=null)'${d['candidates'][symbol]['block_reason']}'].join(' • '))],
   )),
   if(pos!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text('الصفقة الافتراضية ${pos['symbol']} • الدخول ${pos['entry_price']} • الوقف ${pos['stop_loss']} • الهدف ${pos['take_profit_1']} • العائم ${pos['unrealized_pnl']} USDT')),
  ]));
 }
}
