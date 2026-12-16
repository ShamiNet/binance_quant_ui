import 'dart:async';

import 'package:flutter/material.dart';

import '../quant_theme.dart';
import 'paper_five_readiness.dart';
import '../services/quant_api_service.dart';

class PaperTrialPanel extends StatefulWidget {
  final QuantApiService api;
  const PaperTrialPanel({super.key, required this.api});

  @override
  State<PaperTrialPanel> createState() => _PaperTrialPanelState();
}

class _PaperTrialPanelState extends State<PaperTrialPanel> {
  Timer? _timer;
  Map<String, dynamic>? _data;
  String? _error;
  bool _busy = false;
  String? _lastEvent;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh([Map<String, dynamic>? settings]) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await widget.api.paperTrial(settings: settings);
      if (!mounted) return;
      final events = (result['events'] as List?) ?? [];
      if (events.isNotEmpty) {
        final latest = Map<String, dynamic>.from(events.last as Map);
        final identity = '${latest['at']}:${latest['message']}';
        if (_lastEvent != null && identity != _lastEvent) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(latest['message'].toString())));
        }
        _lastEvent = identity;
      }
      setState(() {
        _data = result;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _configure(String key, bool value) {
    final data = _data!;
    _refresh({
      'monitoring': data['monitoring'] == true,
      'auto_paper': data['auto_paper'] == true,
      'telegram': data['telegram'] == true,
      key: value,
    });
  }

  String _number(dynamic value, [int digits = 4]) =>
      value is num ? value.toStringAsFixed(digits) : '—';

  Widget _card(String title, List<Widget> children) => Card(
    color: QuantTheme.surface,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: QuantTheme.cyan,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );

  Widget _levels(Map data) => Wrap(
    spacing: 22,
    runSpacing: 10,
    children: [
      Text(
        'الدخول: ${_number(data['simulated_entry'] ?? data['entry_price'])}',
      ),
      Text('وقف الخسارة: ${_number(data['stop_loss'])}'),
      Text('الهدف الأول: ${_number(data['take_profit_1'])}'),
      Text('الهدف الثاني المرجعي: ${_number(data['take_profit_2'])}'),
      if (data['quantity'] != null)
        Text('الكمية: ${_number(data['quantity'], 8)}'),
      if (data['risk'] != null)
        Text('الخسارة المقدرة عند الوقف: ${_number(data['risk'])} USDT'),
      if (data['net_reward'] != null)
        Text('العائد الصافي المقدر: ${_number(data['net_reward'])} USDT'),
      Text(
        'ثقة النموذج: ${_number(data['ai_confidence'], 1)}% • العتبة: ${_number(data['ai_threshold'], 1)}%',
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final candidates = data?['candidates'] as Map? ?? {};
    final position = data?['position'] as Map?;
    final events = data?['events'] as List? ?? [];
    final trades = data?['trades'] as List? ?? [];
    final settings = data?['settings'] as Map? ?? {};
    final performance = data?['performance'] as Map?;
    final quotes = data?['market_quotes'] as Map? ?? {};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if(data!=null)PaperFiveReadiness(data:data,failed:_error!=null,timeframe:'15m'),
        _card('تجربة 25\$ • محاكاة السوق الفوري', [
          const Text('رصيد افتراضي مستقل • BTC / ETH / SOL • فريم 15 دقيقة'),
          const Text('مصدر التنفيذ: دفتر أوامر Binance Spot الحقيقي • أموال افتراضية فقط.'),
          const SizedBox(height: 8),
          const Text(
            'صفقة واحدة حتى 10 USDT • مخاطرة مستهدفة حتى 0.25 USDT • حد خسارة يومي 0.75 USDT بتوقيت UTC.',
          ),
          const Text(
            'الخروج الكامل عند الهدف الأول أو وقف الخسارة. الهدف الثاني للعرض فقط. قد تتجاوز خسارة الوقف التقدير عند القفزات السعرية.',
          ),
          Text('افتراضات كل جهة: رسوم ${_number(settings['fee_pct'], 2)}% وانزلاق إضافي ${_number(settings['slippage_pct'], 2)}%. رسوم تقديرية وليست رسوم حسابك الفعلية.'),
          const Text('الشراء من عروض البيع، والبيع إلى طلبات الشراء، بمتوسط سعر موزون للحجم عبر مستويات الدفتر؛ ثم يُضاف الانزلاق وتُخصم الرسوم عند الدخول والخروج.'),
          const Text(
            'المتابعة على الخادم كل نصف دقيقة تقريبًا، وقد تفوت حركة بين التحديثات. تنبيهات التطبيق تظهر أثناء فتحه، وTelegram عند تفعيله.',
          ),
          const SizedBox(height: 10),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: QuantTheme.crimson)),
          if (data != null) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('البحث والمتابعة'),
              value: data['monitoring'] == true,
              onChanged: _busy ? null : (v) => _configure('monitoring', v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تنفيذ افتراضي آلي عند اكتمال الشروط'),
              subtitle: const Text(
                'عند إيقافه تستمر التنبيهات ومتابعة أي صفقة افتراضية مفتوحة.',
              ),
              value: data['auto_paper'] == true,
              onChanged: _busy || data['monitoring'] != true
                  ? null
                  : (v) => _configure('auto_paper', v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('إرسال تنبيهات المحاكاة إلى Telegram'),
              value: data['telegram'] == true,
              onChanged: _busy ? null : (v) => _configure('telegram', v),
            ),
            Text(
              'المتاح: ${_number(data['cash'])} USDT • القيمة المقدرة: ${_number(data['equity'])} USDT',
            ),
            Text('نتيجة اليوم المحققة: ${_number(data['daily_pnl'])} USDT'),
            Text('آخر دورة UTC: ${data['last_cycle'] ?? 'لم تبدأ بعد'}'),
            if (data['notification_error'] != null)
              Text(data['notification_error'].toString(), style: const TextStyle(color: QuantTheme.amber)),
            if (data['error'] != null)
              Text(
                data['error'].toString(),
                style: const TextStyle(color: QuantTheme.amber),
              ),
          ],
          TextButton.icon(
            onPressed: _busy ? null : () => _refresh(),
            icon: const Icon(Icons.refresh),
            label: Text(_busy ? 'جارٍ التحديث…' : 'تحديث الحالة'),
          ),
          const Text('التداول الحقيقي غير مفعّل في هذه التجربة.'),
        ]),
        if (performance != null)
          _card('تقييم المحاكاة بعد تكاليف التنفيذ', [
            Text('الصفقات المغلقة المحفوظة: ${performance['closed_trades']} • الرابحة: ${performance['wins']}'),
            Text('الربح المحقق الصافي: ${_number(performance['realized_pnl'])} USDT'),
            Text('الرسوم الإجمالية: ${_number(performance['fees'])} USDT'),
            Text('تكلفة الانزلاق الإضافي: ${_number(performance['slippage_cost'], 6)} USDT • أثر عمق الدفتر: ${_number(performance['depth_cost'], 6)} USDT'),
            Text('التغير في قيمة المحفظة عن 25 USDT: ${_number(performance['equity_change'])} USDT'),
            const Text('ملخص الصفقات يشمل آخر 75 صفقة محفوظة. الانزلاق وأثر العمق داخل أسعار التنفيذ بالفعل؛ لا يُخصمان مرتين. الصفقات الأقدم قد لا تتضمن تفصيل التكلفة.'),
          ]),
        if (position != null)
          _card('الصفقة الافتراضية المفتوحة • ${position['symbol']}', [
            _levels(position),
            const SizedBox(height: 10),
            Text('التكلفة مع الرسوم: ${_number(position['cost'])} USDT'),
            Text('رسوم الدخول: ${_number(position['entry_fee'], 6)} USDT • الانزلاق: ${_number(position['entry_slippage_cost'], 6)} USDT'),
            Text('سعر العرض المرجعي: ${_number(position['entry_reference_ask'], 8)} • متوسط الدفتر: ${_number(position['entry_book_vwap'], 8)}'),
            Text('لقطة السوق عند الدخول UTC: ${position['entry_market_at'] ?? 'غير متاحة للصفقة القديمة'}'),
            Text(
              'النتيجة العائمة المقدرة: ${_number(position['unrealized_pnl'])} USDT',
            ),
          ]),
        for (final symbol in const ['BTC/USDT', 'ETH/USDT', 'SOL/USDT'])
          _card(symbol, [
            if (quotes[symbol] is Map) Text('السوق الحقيقي • طلب ${_number(quotes[symbol]['bid'], 8)} / عرض ${_number(quotes[symbol]['ask'], 8)} • UTC ${quotes[symbol]['at']}'),
            if (candidates[symbol] is Map) ...[
              Text(switch (candidates[symbol]['status']) {
                'ready' => 'إشارة مكتملة؛ التنفيذ يخضع لفحص التكلفة والمخاطرة',
                'approaching' => 'اقتراب فرصة محتملة • انتظار التأكيد',
                'error' => 'تعذر تحديث الزوج',
                'blocked' => 'الإشارة مكتملة • التنفيذ محظور للسبب الموضح أدناه',
                _ => 'انتظار فرصة',
              }),
              const SizedBox(height: 10),
              _levels(candidates[symbol] as Map),
              const SizedBox(height: 8),
              for (final check in candidates[symbol]['entry_checks'] as List? ?? [])
                Text('${check['passed'] == true ? '✅' : '⏳'} ${check['label']}: ${check['detail']}'),
              if (candidates[symbol]['alert_eligible'] == false)
                const Text('تنبيه الاقتراب مؤجل حتى اجتياز شروط الجودة الأساسية.', style: TextStyle(color: QuantTheme.amber)),
              if (candidates[symbol]['rationale'] != null)
                Text('${candidates[symbol]['rationale']}'),
              if (candidates[symbol]['block_reason'] != null)
                Text(
                  '${candidates[symbol]['block_reason']}',
                  style: const TextStyle(color: QuantTheme.amber),
                ),
            ] else
              const Text('بانتظار تشغيل المتابعة وجلب البيانات.'),
          ]),
        _card('سجل الصفقات الافتراضية', [
          if (trades.isEmpty) const Text('لا توجد صفقات مغلقة بعد.'),
          for (final trade in trades.reversed)
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(
              '${trade['symbol']} • ${trade['reason'] == 'stop_loss' ? 'وقف الخسارة' : 'الهدف الأول'} • الصافي ${_number(trade['pnl'])} USDT • ${trade['closed_at']}',
            ),
            Text('الدخول ${_number(trade['entry_price'], 8)} • الخروج ${_number(trade['exit_price'], 8)} • الرسوم ${_number(trade['total_fees'], 6)} USDT'),
            if (trade['cost_breakdown_complete'] == true)
              Text('تكلفة الانزلاق ${_number(trade['total_slippage_cost'], 6)} USDT • أثر العمق ${_number(trade['total_depth_cost'], 6)} USDT'),
            const Divider(),
          ]),
        ]),
        _card('سجل التنبيهات • UTC', [
          if (events.isEmpty) const Text('لا توجد تنبيهات بعد.'),
          for (final event in events.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('${event['at']}\n${event['message']}'),
            ),
        ]),
      ],
    );
  }
}
