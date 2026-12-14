import 'dart:async';

import 'package:flutter/material.dart';

import '../quant_theme.dart';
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card('تجربة 25\$ • محاكاة السوق الفوري', [
          const Text('رصيد افتراضي مستقل • BTC / ETH / SOL • فريم 15 دقيقة'),
          const SizedBox(height: 8),
          const Text(
            'صفقة واحدة حتى 10 USDT • مخاطرة مستهدفة حتى 0.25 USDT • حد خسارة يومي 0.75 USDT بتوقيت UTC.',
          ),
          const Text(
            'الخروج الكامل عند الهدف الأول أو وقف الخسارة. الهدف الثاني للعرض فقط. قد تتجاوز خسارة الوقف التقدير عند القفزات السعرية.',
          ),
          const Text(
            'افتراضات المحاكاة: رسوم 0.1% وانزلاق إضافي 0.05% لكل جهة، مع عمق دفتر الأوامر. ليست رسوم حسابك الفعلية.',
          ),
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
        if (position != null)
          _card('الصفقة الافتراضية المفتوحة • ${position['symbol']}', [
            _levels(position),
            const SizedBox(height: 10),
            Text('التكلفة مع الرسوم: ${_number(position['cost'])} USDT'),
            Text(
              'النتيجة العائمة المقدرة: ${_number(position['unrealized_pnl'])} USDT',
            ),
          ]),
        for (final symbol in const ['BTC/USDT', 'ETH/USDT', 'SOL/USDT'])
          _card(symbol, [
            if (candidates[symbol] is Map) ...[
              Text(switch (candidates[symbol]['status']) {
                'ready' => 'إشارة مكتملة؛ التنفيذ يخضع لفحص التكلفة والمخاطرة',
                'approaching' => 'اقتراب فرصة محتملة • انتظار التأكيد',
                'error' => 'تعذر تحديث الزوج',
                _ => 'انتظار فرصة',
              }),
              const SizedBox(height: 10),
              _levels(candidates[symbol] as Map),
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
            Text(
              '${trade['symbol']} • ${trade['reason'] == 'stop_loss' ? 'وقف الخسارة' : 'الهدف الأول'} • الصافي ${_number(trade['pnl'])} USDT • ${trade['closed_at']}',
            ),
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
