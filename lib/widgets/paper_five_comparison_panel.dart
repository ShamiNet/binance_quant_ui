import 'dart:async';
import 'package:flutter/material.dart';
import '../services/quant_api_service.dart';
class PaperFiveComparisonPanel extends StatefulWidget {
 final QuantApiService api;
 const PaperFiveComparisonPanel({super.key,required this.api});
 @override
 State<PaperFiveComparisonPanel> createState()=>_PaperFiveComparisonPanelState();
}
class _PaperFiveComparisonPanelState extends State<PaperFiveComparisonPanel>{
 Timer? timer;Map<String,dynamic>? data;String? error;bool busy=false;
 @override
 void initState(){super.initState();refresh();timer=Timer.periodic(const Duration(seconds:10),(_)=>refresh());}
 @override
 void dispose(){timer?.cancel();super.dispose();}
 Future<void> refresh([Map<String,dynamic>? settings])async{
  if(busy)return;setState(()=>busy=true);
  try{if(settings!=null)await widget.api.paperFiveComparison(settings:settings);final result=await widget.api.paperFiveComparison();if(mounted)setState((){data=result;error=null;});}
  catch(e){if(mounted)setState(()=>error=e.toString());}
  finally{if(mounted)setState(()=>busy=false);}
 }
 String title(String id)=>{'baseline_v1':'الحالية • نسخة مقارنة جديدة','pullback_v2':'V2 • ارتداد مع الاتجاه','breakout_v2':'V2 • اختراق مؤكد','rebound_baseline_5m_v1':'مرجع 5 دقائق • مقارنة الارتداد','quick_rebound_3m_v1':'ارتداد سريع • 3 دقائق • محاكاة فقط'}[id]??id;
 String n(dynamic v)=>v is num?v.toStringAsFixed(4):'—';
 @override
 Widget build(BuildContext context){
  final wallets=data?['wallets'] as Map? ?? {};final history=data?['historical'] as Map?;
  final monitoring=wallets.isNotEmpty&&wallets.values.every((v)=>v['monitoring']==true);
  final auto=wallets.isNotEmpty&&wallets.values.every((v)=>v['auto_paper']==true);
  return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   const Text('مختبر مقارنة الاستراتيجيات',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
   const Text('محافظ مقارنة مستقلة، كل واحدة 25 USDT افتراضية. تجربة الارتداد السريع على 3 دقائق مستقلة عن مرجع 5 دقائق. محفظتك الأصلية لا تتغير؛ لا توجد صفقات حقيقية.'),
   if(error!=null)Text(error!,style:const TextStyle(color:Colors.orange)),
   if(busy)const LinearProgressIndicator(),
   if(wallets.isNotEmpty)...[
    SwitchListTile(title:const Text('تنبيهات Telegram • محافظ المقارنة'),value:wallets.values.every((v)=>v['zone_alerts']==true),
      onChanged:busy?null:(v)=>refresh({'monitoring':monitoring,'auto_paper':auto,'zone_alerts':v})),
    SwitchListTile(title:const Text('متابعة محافظ المقارنة'),value:monitoring,onChanged:busy?null:(v)=>refresh({'monitoring':v,'auto_paper':auto})),
    SwitchListTile(title:const Text('التنفيذ الافتراضي للمقارنة'),value:auto,onChanged:busy||!monitoring?null:(v)=>refresh({'monitoring':true,'auto_paper':v})),
    for(final entry in wallets.entries)Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(title('${entry.key}'),style:const TextStyle(fontWeight:FontWeight.bold)),
     Text('القيمة ${n(entry.value['equity'])} USDT • التغير عن 25: ${n((entry.value['equity'] as num)-25)} USDT'),
     Text('الصفقات ${entry.value['performance']['closed_trades']} • الرابحة ${entry.value['performance']['wins']} • الرسوم ${n(entry.value['performance']['fees'])} USDT (آخر 75 صفقة)'),
     if(entry.value['error']!=null)Text('${entry.value['error']}'),
     if(entry.value['notification_error']!=null)Text('${entry.value['notification_error']}'),
     for(final c in (entry.value['candidates'] as Map? ?? {}).values)
      Text('${c['symbol']} • ${c['regime']??'قواعد النسخة الحالية'} • ${c['status']} • ${c['block_reason']??(c['reasons'] as List? ?? []).join('، ')}'),
    ]))),
   ],
   if(data?['rebound_historical'] is Map) ExpansionTile(title:const Text('مقارنة الارتداد السريع 3 دقائق • بعد الرسوم والانزلاق'),children:[
    const Text('ثلاث فترات ثابتة ورصيد25 USDT لكل استراتيجية. دفتر تاريخي مفترض؛ ليست ضمان ربحية أو تنفيذ مطابق للسوق.'),
    for(final fold in (data!['rebound_historical']['folds'] as List)) ...[
     Text('الفترة ${fold['fold']}'),
     for(final entry in (fold['results'] as Map).entries)
      Text('${entry.key == 'baseline_5m' ? 'الحالية 5 دقائق' : 'ارتداد سريع 3 دقائق'} • صافي ${n(entry.value['net_usdt'])} USDT • صفقات ${entry.value['trades']} • رابحة ${entry.value['wins']} • تراجع ${n(entry.value['max_drawdown_pct'])}% • معامل ربح ${n(entry.value['profit_factor'])}'),
    ],
   ]),
   ExpansionTile(title:const Text('نتائج الاختبار التاريخي بعد التكاليف'),children:[
    if(history==null)const Text('نتائج المقارنة غير متاحة بعد.'),
    if(history!=null)...[
     const Text('ثلاث فترات منفصلة دون ضبط المعلمات على النتائج. أسعار OHLC مع افتراضات للسيولة؛ ليست مطابقة كاملة لتنفيذ السوق أو إثبات ربحية.'),
     Text('قرار الاعتماد: ${history['promotion']?['message']??'لا توجد ترقية مثبتة بعد'}'),
     for(final fold in history['folds'] as List? ?? [])...[
      Text('الفترة ${fold['fold']} • ${fold['start_utc']} → ${fold['end_utc']}'),
      for(final entry in (fold['results'] as Map).entries)Text('${title('${entry.key}')} • صافي ${n(entry.value['net_usdt'])} USDT • تراجع ${n(entry.value['max_drawdown_pct'])}% • الصفقات ${entry.value['trades']} • الرابحة ${entry.value['wins']}'),
     ],
    ],
   ]),
  ])));
 }
}
