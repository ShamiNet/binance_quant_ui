import 'dart:async';

import 'package:flutter/material.dart';

import '../../quant_theme.dart';
import '../../services/quant_api_service.dart';
import '../info_explain_box.dart';
import '../inspection/inspection_formatters.dart';

class PositionGuardPanel extends StatefulWidget {
  const PositionGuardPanel({super.key});

  @override
  State<PositionGuardPanel> createState() => PositionGuardPanelState();
}

class PositionGuardPanelState extends State<PositionGuardPanel> {
  final QuantApiService _api = QuantApiService();
  bool _guardEnabled = true;
  List<dynamic> _guardedPositions = [];
  List<dynamic> _guardLogs = [];
  Timer? _guardTimer;

  @override
  void initState() {
    super.initState();
    loadGuardStatus();
    _guardTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) loadGuardStatus();
    });
  }

  @override
  void dispose() {
    _guardTimer?.cancel();
    _api.close();
    super.dispose();
  }

  Future<void> loadGuardStatus() async {
    try {
      final status = await _api.getPositionGuardStatus();
      if (!mounted) return;
      final rawPos = (status['positions'] as List<dynamic>?) ?? [];
      final rawLogs = (status['recent_logs'] as List<dynamic>?) ?? [];
      setState(() {
        _guardEnabled = status['guard_enabled'] == true;
        _guardedPositions = rawPos;
        _guardLogs = rawLogs;
      });
    } catch (_) {}
  }

  Future<void> _toggleGuard(bool value) async {
    final updated = await _api.togglePositionGuard(value);
    if (!mounted) return;
    setState(() => _guardEnabled = updated);
  }

  Future<void> _removeGuard(String symbol) async {
    await _api.removeGuardedPosition(symbol);
    await loadGuardStatus();
  }

  @override
  Widget build(BuildContext context) {
    final guardAccent = _guardEnabled ? QuantTheme.emerald : QuantTheme.muted;

    return InfoExplainBox(
      title: 'مراقب الصفقات وإدارة المخاطر الآلي (Position Guard)',
      benefit:
          'يراقب صفقاتك المفتوحة في الخلفية كل 4 ثوانٍ لحماية أرباحك وتقليل خسائرك تلقائياً دون تدخل يدوي.',
      howToUse:
          'اترك المفتاح مفعلاً؛ عند شراء أي عملة من المنصة سينقل النظام وقف الخسارة إلى نقطة التعادل (Break-Even) ثم يلاحق الأرباح (Trailing Stop) ويغلق الصفقة عند تحقق الهدف.',
      accentColor: QuantTheme.emerald,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(
          borderColor: _guardEnabled
              ? QuantTheme.emerald.withValues(alpha: 0.42)
              : QuantTheme.line,
          glow: _guardEnabled && _guardedPositions.isNotEmpty,
          radius: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: guardAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: guardAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Icon(
                    Icons.security_rounded,
                    color: guardAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مراقب الصفقات وإدارة المخاطر في الخلفية (Position Guard)',
                        style: TextStyle(
                          color: QuantTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'يدير تلقائياً تأمين نقطة الدخول (Break-Even)، الوقف المتحرك (Trailing Stop)، والإغلاق الآلي عند تحقق TP1 أو SL كل 4 ثوانٍ.',
                        style: TextStyle(
                          color: QuantTheme.muted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: QuantTheme.pillBadgeDecoration(
                    guardAccent,
                    radius: 20,
                    fillAlpha: 0.12,
                    borderAlpha: 0.45,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: guardAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _guardEnabled
                            ? 'نشط (${_guardedPositions.length} صفقات مراقبة)'
                            : 'متوقف مؤقتاً',
                        style: QuantTheme.tabularNumberStyle(
                          color: guardAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                InfoExplainBox(
                  title: 'تشغيل / إيقاف الحماية الآلية',
                  benefit:
                      'يتحكم في تفعيل المراقبة التلقائية للصفقات في الخلفية.',
                  howToUse:
                      'اتركه مفعلاً دائماً لضمان الإغلاق الآلي عند الأهداف أو وقف الخسارة.',
                  accentColor: QuantTheme.emerald,
                  child: Switch(
                    value: _guardEnabled,
                    onChanged: _toggleGuard,
                  ),
                ),
              ],
            ),
            if (_guardedPositions.isEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: QuantTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: QuantTheme.cyan,
                      size: 17,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'لا توجد صفقات تحت المراقبة حالياً. عند تنفيذ أي صفقة شراء جديدة من المنصة ستظهر هنا تلقائياً.',
                        style: TextStyle(
                          color: QuantTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              ..._guardedPositions.map((rawItem) {
                final pos = Map<String, dynamic>.from(rawItem as Map);
                final sym = (pos['symbol'] ?? '').toString();
                final entry = (pos['entry_price'] as num?)?.toDouble() ?? 0.0;
                final last = (pos['last_price'] as num?)?.toDouble() ?? entry;
                final sl = (pos['stop_loss'] as num?)?.toDouble() ?? 0.0;
                final tp1 = (pos['take_profit_1'] as num?)?.toDouble() ?? 0.0;
                final pnl =
                    (pos['unrealized_pnl_pct'] as num?)?.toDouble() ?? 0.0;
                final beTriggered = pos['break_even_triggered'] == true;
                final trailingOn = pos['trailing_stop_enabled'] == true;
                final pnlColor =
                    pnl >= 0 ? QuantTheme.emerald : QuantTheme.crimson;

                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: pnlColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: QuantTheme.raised,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: QuantTheme.line),
                              ),
                              child: Text(
                                sym,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: QuantTheme.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              'دخول: ${formatCryptoPrice(entry)}  |  حالي: ${formatCryptoPrice(last)}',
                              style: QuantTheme.tabularNumberStyle(
                                color: QuantTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'SL المحدّث: ${formatCryptoPrice(sl)}  |  TP1: ${formatCryptoPrice(tp1)}',
                              style: QuantTheme.tabularNumberStyle(
                                color: QuantTheme.amber,
                                fontSize: 12,
                              ),
                            ),
                            if (beTriggered)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: QuantTheme.pillBadgeDecoration(
                                  QuantTheme.cyan,
                                  radius: 7,
                                ),
                                child: const Text(
                                  'Break-Even مؤمّن',
                                  style: TextStyle(
                                    color: QuantTheme.cyan,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (trailingOn)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: QuantTheme.pillBadgeDecoration(
                                  QuantTheme.violet,
                                  radius: 7,
                                ),
                                child: const Text(
                                  'Trailing Stop',
                                  style: TextStyle(
                                    color: QuantTheme.violet,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: QuantTheme.pillBadgeDecoration(
                                pnlColor,
                                radius: 7,
                                fillAlpha: 0.14,
                              ),
                              child: Text(
                                '${pnl >= 0 ? '+' : ''}${pnl.toStringAsFixed(2)}%',
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: pnlColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'إيقاف المراقبة لهذه العملة',
                        icon: const Icon(
                          Icons.close_rounded,
                          color: QuantTheme.muted,
                          size: 18,
                        ),
                        onPressed: () => _removeGuard(sym),
                      ),
                    ],
                  ),
                );
              }),
            ],
            if (_guardLogs.isNotEmpty) ...[
              const SizedBox(height: 10),
              Builder(
                builder: (_) {
                  final lastLog = Map<String, dynamic>.from(
                    _guardLogs.last as Map,
                  );
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: QuantTheme.emerald.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: QuantTheme.emerald.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_toggle_off_rounded,
                          size: 15,
                          color: QuantTheme.emerald,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            'آخر إغلاق آلي: ${lastLog['symbol']} (${lastLog['reason']}) | العائد: ${lastLog['pnl_pct']}%',
                            style: QuantTheme.tabularNumberStyle(
                              color: QuantTheme.emerald,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}