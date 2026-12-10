import 'dart:async';

import 'package:flutter/material.dart';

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
    return InfoExplainBox(
      title: 'مراقب الصفقات وإدارة المخاطر الآلي (Position Guard)',
      benefit: 'يراقب صفقاتك المفتوحة في الخلفية كل 4 ثوانٍ لحماية أرباحك وتقليل خسائرك تلقائياً دون تدخل يدوي.',
      howToUse: 'اترك المفتاح مفعلاً؛ عند شراء أي عملة من المنصة سينقل النظام وقف الخسارة إلى نقطة التعادل (Break-Even) ثم يلاحق الأرباح (Trailing Stop) ويغلق الصفقة عند تحقق الهدف.',
      accentColor: const Color(0xFF00E676),
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF172033),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _guardEnabled
                ? const Color(0xFF00E676).withValues(alpha: 0.45)
                : Colors.white12,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.security,
                  color: _guardEnabled ? const Color(0xFF00E676) : Colors.grey,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'مراقب الصفقات وإدارة المخاطر في الخلفية (Position Guard)',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _guardEnabled
                        ? Colors.green.withValues(alpha: 0.18)
                        : Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _guardEnabled
                        ? 'نشط (${_guardedPositions.length} صفقات مراقبة)'
                        : 'متوقف مؤقتاً',
                    style: TextStyle(
                      color: _guardEnabled
                          ? Colors.greenAccent
                          : Colors.white60,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InfoExplainBox(
                  title: 'تشغيل / إيقاف الحماية الآلية',
                  benefit:
                      'يتحكم في تفعيل المراقبة التلقائية للصفقات في الخلفية.',
                  howToUse: 'اتركه مفعلاً دائماً لضمان الإغلاق الآلي عند الأهداف أو وقف الخسارة.',
                  accentColor: const Color(0xFF00E676),
                  child: Switch(
                    value: _guardEnabled,
                    activeThumbColor: const Color(0xFF00E676),
                    onChanged: _toggleGuard,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'يدير تلقائياً تأمين نقطة الدخول (Break-Even)، الوقف المتحرك (Trailing Stop)، والإغلاق الآلي عند تحقق TP1 أو SL كل 4 ثوانٍ.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            if (_guardedPositions.isEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF101624),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.white54, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'لا توجد صفقات تحت المراقبة حالياً. عند تنفيذ أي صفقة شراء جديدة من المنصة ستظهر هنا تلقائياً.',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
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

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101624),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        sym,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'دخول: ${formatCryptoPrice(entry)}  |  حالي: ${formatCryptoPrice(last)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'SL المحدّث: ${formatCryptoPrice(sl)}  |  TP1: ${formatCryptoPrice(tp1)}',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                      ),
                      if (beTriggered)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.cyan.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Break-Even مؤمّن',
                            style: TextStyle(
                              color: Colors.cyanAccent,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      if (trailingOn)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Trailing Stop',
                            style: TextStyle(
                              color: Colors.purpleAccent,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      Text(
                        '${pnl >= 0 ? '+' : ''}${pnl.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: pnl >= 0
                              ? Colors.greenAccent
                              : Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      IconButton(
                        tooltip: 'إيقاف المراقبة لهذه العملة',
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white54,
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
              const SizedBox(height: 8),
              Builder(
                builder: (_) {
                  final lastLog = Map<String, dynamic>.from(
                    _guardLogs.last as Map,
                  );
                  return Text(
                    'آخر إغلاق آلي: ${lastLog['symbol']} (${lastLog['reason']}) | العائد: ${lastLog['pnl_pct']}%',
                    style: const TextStyle(
                      color: Colors.tealAccent,
                      fontSize: 11.5,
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
