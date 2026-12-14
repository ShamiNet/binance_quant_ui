import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/guard_status.dart';
import 'guard_close_details_dialog.dart';
import '../../quant_theme.dart';
import '../../services/quant_api_service.dart';
import '../info_explain_box.dart';
import '../inspection/inspection_formatters.dart';
import 'guard_summary_bar.dart';
import 'guarded_position_card.dart';

class PositionGuardPanel extends StatefulWidget {
  const PositionGuardPanel({super.key});

  @override
  State<PositionGuardPanel> createState() => PositionGuardPanelState();
}

class PositionGuardPanelState extends State<PositionGuardPanel> {
  final QuantApiService _api = QuantApiService();
  bool _guardEnabled = true;
  PositionGuardStatus? _status;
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
      final raw = await _api.getPositionGuardStatus();
      if (!mounted) return;
      final parsed = PositionGuardStatus.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      setState(() {
        _guardEnabled = parsed.guardEnabled;
        _status = parsed;
      });
    } catch (_) {}
  }

  Future<void> _toggleGuard(bool value) async {
    final updated = await _api.togglePositionGuard(value);
    if (!mounted) return;
    setState(() => _guardEnabled = updated);
    await loadGuardStatus();
  }

  Future<void> _removeGuard(String symbol) async {
    await _api.removeGuardedPosition(symbol);
    await loadGuardStatus();
  }

  String _formatExitReason(String reason) {
    switch (reason) {
      case 'TAKE_PROFIT_1':
        return 'هدف TP1';
      case 'TRAILING_SL':
        return 'وقف متحرك';
      case 'BREAK_EVEN_SL':
        return 'وقف تأمين الدخول';
      case 'STOP_LOSS':
        return 'وقف خسارة SL';
      default:
        return reason;
    }
  }

  String _formatCheckClock(String? isoTime) {
    if (isoTime == null || !isoTime.contains('T')) return '';
    return isoTime.split('T').last;
  }

  void _showCloseEvidence(GuardExecutionLog log) {
    showDialog<void>(
      context: context,
      builder: (context) => GuardCloseDetailsDialog(log: log),
    );
  }

  @override
  Widget build(BuildContext context) {
    final positions = _status?.positions ?? const <GuardedPosition>[];
    final logs = _status?.recentLogs ?? const <GuardExecutionLog>[];
    final guardAccent = _guardEnabled ? QuantTheme.emerald : QuantTheme.muted;
    final lastClock = _formatCheckClock(_status?.lastCheckAt);

    return InfoExplainBox(
      title: 'مراقب الصفقات وإدارة المخاطر الآلي (Position Guard)',
      benefit: 'يراقب صفقاتك المفتوحة في الخلفية كل 4 ثوانٍ لحماية أرباحك وتقليل خسائرك تلقائياً مع تحليل لحظي للقيمة والمخاطر والسيولة.',
      howToUse: 'اترك المفتاح مفعلاً؛ يعرض المراقب شريط التقدم السعري بين وقف الخسارة والهدف، وينقل الوقف لنقطة التعادل ثم يلاحق القمم تلقائياً.',
      accentColor: QuantTheme.emerald,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(
          borderColor: _guardEnabled
              ? QuantTheme.emerald.withValues(alpha: 0.42)
              : QuantTheme.line,
          glow: _guardEnabled && positions.isNotEmpty,
          radius: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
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
                    const Column(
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
                          'تحليل لحظي للقيمة، العائد للمخاطرة (R:R)، تأمين نقطة الدخول، وملاحقة القمم كل 4 ثوانٍ.',
                          style: TextStyle(
                            color: QuantTheme.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (lastClock.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: QuantTheme.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: QuantTheme.line),
                        ),
                        child: Text(
                          'آخر فحص: $lastClock',
                          style: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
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
                                ? 'نشط (${positions.length} صفقات مراقبة)'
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
                    InfoExplainBox(
                      title: 'تشغيل / إيقاف الحماية الآلية',
                      benefit: 'يتحكم في تفعيل المراقبة التلقائية للصفقات في الخلفية.',
                      howToUse: 'اتركه مفعلاً دائماً لضمان الإغلاق الآلي عند الأهداف أو وقف الخسارة.',
                      accentColor: QuantTheme.emerald,
                      child: Switch(
                        value: _guardEnabled,
                        onChanged: _toggleGuard,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (_status != null &&
                (positions.isNotEmpty || logs.isNotEmpty)) ...[
              const SizedBox(height: 14),
              GuardSummaryBar(summary: _status!.summary),
            ],
            if (positions.isEmpty) ...[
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
                        'لا توجد صفقات تحت المراقبة حالياً. عند تنفيذ أي صفقة شراء جديدة من المنصة ستظهر هنا مع كافة حساباتها اللحظية.',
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
              for (final pos in positions)
                GuardedPositionCard(
                  position: pos,
                  onRemove: () => _removeGuard(pos.symbol),
                ),
            ],
            if (logs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: QuantTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.history_toggle_off_rounded,
                          size: 15,
                          color: QuantTheme.cyan,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'سجل الإغلاق الآلي الأخير',
                          style: TextStyle(
                            color: QuantTheme.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final log in logs.reversed.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              log.symbol,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: QuantTheme.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: QuantTheme.pillBadgeDecoration(
                                log.pnlPct >= 0
                                    ? QuantTheme.emerald
                                    : QuantTheme.crimson,
                                radius: 6,
                              ),
                              child: Text(
                                _formatExitReason(log.reason),
                                style: TextStyle(
                                  color: log.pnlPct >= 0
                                      ? QuantTheme.emerald
                                      : QuantTheme.crimson,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              'إغلاق: ${formatCryptoPrice(log.exitPrice)}',
                              textDirection: TextDirection.ltr,
                              style: QuantTheme.tabularNumberStyle(
                                color: QuantTheme.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              '${log.pnlPct >= 0 ? '+' : ''}${log.pnlPct.toStringAsFixed(2)}% (${log.pnlUsdt >= 0 ? '+' : ''}\$${log.pnlUsdt.toStringAsFixed(2)})',
                              textDirection: TextDirection.ltr,
                              style: QuantTheme.tabularNumberStyle(
                                color: log.pnlPct >= 0
                                    ? QuantTheme.emerald
                                    : QuantTheme.crimson,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                            TextButton(
                              onPressed: () => _showCloseEvidence(log),
                              child: const Text('تفاصيل الإغلاق'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
