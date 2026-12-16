import 'dart:async';

import 'package:flutter/material.dart';

import 'entry_decision_card.dart';
import 'opportunity_monitor_card.dart';

class PaperFiveReadiness extends StatefulWidget {
  final Map<String, dynamic> data;
  final bool failed;
  final String timeframe;
  final bool showDecision;
  final bool decisionOnly;
  final bool compact;
  const PaperFiveReadiness({
    super.key,
    required this.data,
    this.failed = false,
    this.timeframe = '5m',
    this.showDecision = true,
    this.decisionOnly = false,
    this.compact = true,
  });
  @override
  State<PaperFiveReadiness> createState() => _PaperFiveReadinessState();
}

class _PaperFiveReadinessState extends State<PaperFiveReadiness> {
  Timer? timer;
  final Stopwatch elapsed = Stopwatch()..start();
  @override
  void initState() {
    super.initState();
    if (!widget.compact) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(covariant PaperFiveReadiness oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data)) {
      elapsed.reset();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    elapsed.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return OpportunityMonitorCard(
        data: {widget.timeframe == '5m': widget.data},
        failedFrames: {if (widget.failed) widget.timeframe == '5m'},
      );
    }
    final d = widget.data;
    final server = d['server_now_ms'] as num?;
    final current = server == null
        ? null
        : server.toInt() + elapsed.elapsedMilliseconds;
    final close = d['next_candle_close_ms'] as num?;
    final remaining = current == null || close == null
        ? null
        : ((close.toInt() - current) / 1000).ceil();
    final countdown = remaining == null
        ? 'غير متاح'
        : remaining <= 0
        ? 'بانتظار وصول تحليل الشمعة المغلقة'
        : '${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}';
    final position = d['position'] as Map?;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'جاهزية فرص ${widget.timeframe == '15m' ? '15' : '5'} دقائق',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text('إغلاق الشمعة والفحص التالي: $countdown'),
            const Text(
              'التقدّم الفني يقيس القرب من الشروط، وعدد الشروط المؤكدة يظهر منفصلًا. ليس دقة تنبؤ أو احتمال ربح أو موعد دخول؛ وقد يتراجع.',
            ),
            for (final symbol in ['BTC/USDT', 'ETH/USDT', 'SOL/USDT'])
              Builder(
                builder: (context) {
                  final c = (d['candidates'] as Map? ?? {})[symbol] as Map?;
                  final checks =
                      (c?['checks'] ?? c?['entry_checks']) as List? ?? [];
                  final at = DateTime.tryParse('${c?['at']}')
                      ?.millisecondsSinceEpoch;
                  final stale =
                      widget.failed ||
                      d['error'] != null ||
                      d['monitoring'] != true ||
                      current == null ||
                      at == null ||
                      current - at >
                          (widget.timeframe == '15m' ? 90000 : 45000) ||
                      current < at;
                  final raw =
                      c?['technical_progress_pct'] ??
                      c?['readiness_pct'] ??
                      (checks.isEmpty
                          ? null
                          : checks
                                    .where((item) => item['passed'] == true)
                                    .length /
                                checks.length *
                                100);
                  final pct = raw is num && raw.isFinite
                      ? raw.toDouble().clamp(0, 100)
                      : null;
                  final valid = !stale && checks.isNotEmpty && pct != null;
                  final block = c?['block_reason'];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '$symbol • ${valid ? '${pct.toStringAsFixed(1)}% تقدّم فني' : 'الجاهزية غير مؤكدة'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (valid)
                          Text(
                            'الشروط المؤكدة: ${checks.where((item) => item['passed'] == true).length}/${checks.length} • هذه ليست دقة النموذج أو احتمال الربح',
                          ),
                        if (valid && c?['ai_confidence'] is num)
                          Text(
                            'ثقة النموذج: ${(c!['ai_confidence'] as num).toStringAsFixed(2)}% • عتبة القبول: ${c['ai_threshold']}%',
                          ),
                        if (widget.showDecision)
                          EntryDecisionCard(
                            candidate: c ?? {},
                            data: d,
                            valid: valid,
                            symbol: symbol,
                          ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: valid ? pct / 100 : 0,
                          color: !valid
                              ? Colors.grey
                              : block != null
                              ? Colors.orange
                              : Colors.teal,
                          minHeight: 9,
                        ),
                        if (!valid)
                          const Text(
                            'المتابعة متوقفة أو البيانات قديمة/غير متاحة؛ لا تُعرض نسبة جاهزية موثوقة.',
                          ),
                        if (valid) ...[
                          for (final check
                              in widget.decisionOnly ? const [] : checks)
                            Text(
                              '${check['passed'] == true ? '✅' : '⏳'} ${check['label']}: ${check['detail']}${check['progress_pct'] is num ? ' • تقدّم ${(check['progress_pct'] as num).toStringAsFixed(1)}%' : ''}',
                            ),
                          if (!widget.decisionOnly &&
                              c?['breakout_distance_pct'] is num)
                            Text(
                              'المسافة إلى اختراق القمة المرجعية: ${(c!['breakout_distance_pct'] as num).toStringAsFixed(2)}%',
                            ),
                          if (widget.timeframe == '15m' &&
                              c?['distance_pct'] is num)
                            Text(
                              'المسافة إلى منطقة المراقبة: ${(c!['distance_pct'] as num).toStringAsFixed(2)}%',
                            ),
                          if (!widget.decisionOnly && c?['volume_ratio'] is num)
                            Text(
                              'الحجم: ${(c!['volume_ratio'] as num).toStringAsFixed(2)}× المتوسط • المطلوب 1.20×',
                            ),
                          if (block != null)
                            Text(
                              '🚫 مانع التنفيذ: $block',
                              style: const TextStyle(color: Colors.orange),
                            ),
                          if (position != null)
                            Text(
                              'توجد صفقة افتراضية مفتوحة على ${position['symbol']}؛ لا يُفتح مركز إضافي.',
                            ),
                          if (d['auto_paper'] != true)
                            const Text('التنفيذ الآلي الافتراضي متوقف.'),
                          if (pct == 100 &&
                              block == null &&
                              position == null &&
                              d['auto_paper'] == true)
                            const Text(
                              'الشروط الفنية مكتملة؛ الدخول خاضع لفحص السعر والسيولة والمخاطرة في دورة الخادم.',
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
