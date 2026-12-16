import 'dart:async';

import 'package:flutter/material.dart';

import 'entry_decision_card.dart';
import '../quant_theme.dart';

/// A compact, read-only view. A green row never overrides an execution blocker.
class OpportunityMonitorCard extends StatefulWidget {
  final Map<bool, Map<String, dynamic>> data;
  final Set<bool> failedFrames;
  final ValueChanged<bool>? onOpenTrial;
  const OpportunityMonitorCard({
    super.key,
    required this.data,
    this.failedFrames = const {},
    this.onOpenTrial,
  });
  @override
  State<OpportunityMonitorCard> createState() => _OpportunityMonitorCardState();
}

class _OpportunityMonitorCardState extends State<OpportunityMonitorCard> {
  final elapsed = <bool, Stopwatch>{};
  Timer? timer;
  @override
  void initState() {
    super.initState();
    for (final frame in widget.data.keys) {
      elapsed[frame] = Stopwatch()..start();
    }
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant OpportunityMonitorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final frame in widget.data.keys) {
      if (!identical(oldWidget.data[frame], widget.data[frame])) {
        elapsed[frame] = Stopwatch()..start();
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final watch in elapsed.values) {
      watch.stop();
    }
    super.dispose();
  }

  void details(
    String symbol,
    bool five,
    Map<String, dynamic> data,
    Map candidate,
    bool valid,
    String status,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('$symbol • ${five ? '5m' : '15m'}'),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    status,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  EntryDecisionCard(
                    candidate: candidate,
                    data: data,
                    valid: valid,
                    symbol: symbol,
                  ),
                  if (valid) ...[
                    if (candidate['ai_confidence'] is num)
                      Text(
                        'ثقة النموذج: ${candidate['ai_confidence']}% • العتبة: ${candidate['ai_threshold']}%',
                      ),
                    for (final check
                        in (candidate['checks'] ?? candidate['entry_checks'])
                                as List? ??
                            [])
                      Text(
                        '${check['passed'] == true ? '✅' : '⏳'} ${check['label']}: ${check['detail']}',
                      ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'النسبة تقدّم فني وليست احتمال ربح. اللون الأخضر يعني اكتمال الشروط الظاهرة، والتنفيذ يبقى خاضعًا لفحص الخادم.',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (widget.onOpenTrial != null)
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  widget.onOpenTrial!(five);
                },
                child: const Text('فتح التجربة'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  Widget row(String symbol, bool five) {
    final coinColor = switch (symbol) {
      'BTC/USDT' => const Color(0xFFF7931A),
      'ETH/USDT' => const Color(0xFF91AAFF),
      _ => const Color(0xFF65E5CE),
    };
    final data = widget.data[five] ?? <String, dynamic>{};
    final candidate = (data['candidates'] as Map? ?? {})[symbol] as Map? ?? {};
    final checks =
        (candidate['checks'] ?? candidate['entry_checks']) as List? ?? [];
    final server = data['server_now_ms'] as num?;
    final at = DateTime.tryParse('${candidate['at']}')?.millisecondsSinceEpoch;
    final current = server == null
        ? null
        : server.toInt() + (elapsed[five]?.elapsedMilliseconds ?? 0);
    final raw =
        candidate['technical_progress_pct'] ??
        candidate['readiness_pct'] ??
        (checks.isEmpty
            ? null
            : checks.where((c) => c['passed'] == true).length /
                  checks.length *
                  100);
    final valid =
        !widget.failedFrames.contains(five) &&
        data['error'] == null &&
        data['monitoring'] == true &&
        current != null &&
        at != null &&
        current >= at &&
        current - at <= (five ? 45000 : 90000) &&
        checks.isNotEmpty &&
        raw is num &&
        raw.isFinite;
    final ready = checks.isNotEmpty && checks.every((c) => c['passed'] == true);
    final pct = valid ? raw.toDouble().clamp(0, ready ? 100 : 99.9) : null;
    final blocked = candidate['block_reason'] != null;
    final position = data['position'] as Map?;
    final progressColor = Color.lerp(
      Colors.redAccent,
      Colors.amber,
      ((pct ?? 0) / 65).clamp(0, 1),
    )!;
    final color = !valid
        ? Colors.grey
        : blocked
        ? Colors.redAccent
        : position?['symbol'] == symbol
        ? Colors.lightBlue
        : ready && position == null
        ? Colors.greenAccent
        : (pct ?? 0) <= 65
        ? progressColor
        : Color.lerp(Colors.amber, Colors.lightGreenAccent, ((pct! - 65) / 35).clamp(0, 1))!;
    final status = !valid
        ? 'بيانات غير مؤكدة'
        : blocked
        ? 'الدخول ممنوع'
        : position?['symbol'] == symbol
        ? 'صفقة افتراضية مفتوحة'
        : position != null
        ? 'انتظر إغلاق الصفقة الأخرى'
        : ready
        ? 'الشروط الفنية مكتملة'
        : 'انتظار اكتمال الشروط';
    final waiting = checks.where((check) => check is Map && check['passed'] != true);
    final reason = blocked ? '${candidate['block_reason']}'
        : waiting.isNotEmpty ? '${waiting.first['detail'] ?? waiting.first['label'] ?? status}' : status;
    final checkedAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at).toLocal();
    final checkedTime = checkedAt == null ? 'غير متاح'
        : '${checkedAt.hour.toString().padLeft(2, '0')}:${checkedAt.minute.toString().padLeft(2, '0')}:${checkedAt.second.toString().padLeft(2, '0')}';
    return Semantics(
      label:
          '$symbol ${five ? '5' : '15'} دقيقة ${pct?.toStringAsFixed(1) ?? 'غير متاح'} $status',
      button: true,
      child: Tooltip(
        message: '$status\nآخر فحص: $checkedTime\n$reason\nتحديث تلقائي كل 10 ثوانٍ • اضغط للتفاصيل',
        child: InkWell(
          key: ValueKey('opportunity-$symbol-$five'),
          onTap: () => details(symbol, five, data, candidate, valid, status),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 92,
                  child: Text(
                    symbol,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: coinColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                SizedBox(
                  width: 42,
                  child: Text(
                    five ? '5m' : '15m',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 58,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: QuantTheme.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: QuantTheme.line),
                    ),
                    child: Text(
                    pct == null ? '—' : '${pct.toStringAsFixed(1)}%',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: pct == null ? QuantTheme.muted : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: pct == null ? 0 : pct / 100),
                    duration: pct == null ? Duration.zero : const Duration(milliseconds: 350),
                    builder: (context, progress, _) => LinearProgressIndicator(
                    value: progress,
                    color: color,
                    backgroundColor: QuantTheme.background,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'متابعة فرص الفريمات',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              SizedBox(width: 92, child: Text('العملة')),
              SizedBox(width: 42, child: Text('الفريم')),
              SizedBox(width: 12),
              SizedBox(width: 58, child: Text('النسبة')),
              SizedBox(width: 12),
              Expanded(child: Text('التقدّم')),
            ],
          ),
          const Divider(height: 16),
          for (final symbol in ['BTC/USDT', 'ETH/USDT', 'SOL/USDT']) ...[
            if (symbol != 'BTC/USDT')
              const Divider(height: 18, thickness: 1, color: QuantTheme.line),
            for (final five in [false, true])
              if (widget.data.containsKey(five)) row(symbol, five),
          ],
          const Divider(height: 12),
          const Text(
            'الامتلاء واللون حسب النسبة: أحمر ← أصفر ← أخضر • المنع: أحمر • الصفقة المفتوحة: أزرق • غير المحدّث: رمادي',
            style: TextStyle(fontSize: 10),
          ),
          const Text(
            'تقدّم فني، وليس احتمال ربح • تحديث تلقائي كل 10 ثوانٍ • مرّر المؤشر لوقت الفحص وسبب الانتظار، أو اضغط للتفاصيل.',
            style: TextStyle(fontSize: 10),
          ),
        ],
      ),
    ),
  );
}
