import 'dart:async';
import 'package:flutter/material.dart';
import '../models/portfolio_holding.dart';
import '../models/trade_record.dart';
import '../services/quant_api_service.dart';

class PortfolioTabView extends StatefulWidget {
  final bool isLoadingPortfolio;
  final PortfolioSummary? portfolio;
  final TradeLedgerSummary? tradeLedger;
  final Future<dynamic> Function() onRefreshPressed;
  final ValueChanged<PortfolioHolding> onSellPressed;

  const PortfolioTabView({
    super.key,
    required this.isLoadingPortfolio,
    required this.portfolio,
    required this.tradeLedger,
    required this.onRefreshPressed,
    required this.onSellPressed,
  });

  @override
  State<PortfolioTabView> createState() => _PortfolioTabViewState();
}

class _PortfolioTabViewState extends State<PortfolioTabView> {
  final QuantApiService _api = QuantApiService();
  bool _guardEnabled = true;
  List<dynamic> _guardedPositions = [];
  List<dynamic> _guardLogs = [];
  Timer? _guardTimer;

  @override
  void initState() {
    super.initState();
    _loadGuardStatus();
    _guardTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) _loadGuardStatus();
    });
  }

  @override
  void dispose() {
    _guardTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadGuardStatus() async {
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
    await _loadGuardStatus();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoadingPortfolio && widget.portfolio == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final summary = widget.portfolio;
    final ledger = widget.tradeLedger;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPositionGuardPanel(),
          const SizedBox(height: 16),
          _buildPortfolioSummaryHeader(summary),
          const SizedBox(height: 16),
          _buildHoldingsSection(summary),
          const SizedBox(height: 20),
          _buildTradeLedgerSection(ledger),
        ],
      ),
    );
  }

  Widget _buildPositionGuardPanel() {
    return Container(
      padding: const EdgeInsets.all(14),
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
              const Text(
                'مراقب الصفقات وإدارة المخاطر في الخلفية (Position Guard)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                    color: _guardEnabled ? Colors.greenAccent : Colors.white60,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Switch(
                value: _guardEnabled,
                activeThumbColor: const Color(0xFF00E676),
                onChanged: _toggleGuard,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'يدير تلقائياً تأمين نقطة الدخول (Break-Even)، الوقف المتحرك (Trailing Stop)، والإغلاق الآلي عند تحقق TP1 أو SL كل 4 ثوانٍ.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
          if (_guardedPositions.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._guardedPositions.map((rawItem) {
              final pos = Map<String, dynamic>.from(rawItem as Map);
              final sym = (pos['symbol'] ?? '').toString();
              final entry = (pos['entry_price'] as num?)?.toDouble() ?? 0.0;
              final last = (pos['last_price'] as num?)?.toDouble() ?? entry;
              final sl = (pos['stop_loss'] as num?)?.toDouble() ?? 0.0;
              final tp1 = (pos['take_profit_1'] as num?)?.toDouble() ?? 0.0;
              final pnl = (pos['unrealized_pnl_pct'] as num?)?.toDouble() ?? 0.0;
              final beTriggered = pos['break_even_triggered'] == true;
              final trailingOn = pos['trailing_stop_enabled'] == true;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF101624),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    Text(
                      sym,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'دخول: ${entry.toStringAsFixed(4)} | حالي: ${last.toStringAsFixed(4)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'SL المحدّث: ${sl.toStringAsFixed(4)} | TP1: ${tp1.toStringAsFixed(4)}',
                      style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    if (beTriggered)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        margin: const EdgeInsets.only(left: 6),
                        decoration: BoxDecoration(
                          color: Colors.cyan.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Break-Even مؤمّن',
                          style: TextStyle(color: Colors.cyanAccent, fontSize: 10),
                        ),
                      ),
                    if (trailingOn)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.purple.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Trailing Stop',
                          style: TextStyle(color: Colors.purpleAccent, fontSize: 10),
                        ),
                      ),
                    const Spacer(),
                    Text(
                      '${pnl >= 0 ? '+' : ''}${pnl.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: pnl >= 0 ? Colors.greenAccent : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'إيقاف المراقبة لهذه العملة',
                      icon: const Icon(Icons.close, color: Colors.white54, size: 18),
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
                final lastLog = Map<String, dynamic>.from(_guardLogs.last as Map);
                return Text(
                  'آخر إغلاق آلي: ${lastLog['symbol']} (${lastLog['reason']}) | العائد: ${lastLog['pnl_pct']}%',
                  style: const TextStyle(color: Colors.tealAccent, fontSize: 11),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPortfolioSummaryHeader(PortfolioSummary? summary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          _summaryTile(
            'الرصيد المتاح (USDT)',
            summary != null ? '\$${summary.usdtAvailable.toStringAsFixed(2)}' : '--',
            const Color(0xFF00E676),
          ),
          const SizedBox(width: 24),
          _summaryTile(
            'إجمالي قيمة المحفظة',
            summary != null ? '\$${summary.totalPortfolioUsdt.toStringAsFixed(2)}' : '--',
            const Color(0xFFF0B90B),
          ),
          const SizedBox(width: 24),
          _summaryTile(
            'عدد العملات المحتفظ بها',
            summary != null ? '${summary.holdings.length}' : '0',
            Colors.cyanAccent,
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () async {
              await widget.onRefreshPressed();
              await _loadGuardStatus();
            },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('تحديث المحفظة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2962FF),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildHoldingsSection(PortfolioSummary? summary) {
    final holdings = summary?.holdings ?? [];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'الأصول الفورية المفتوحة (Spot Holdings)',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (holdings.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'لا توجد عملات مشتراة حالياً في محفظة Testnet.',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingTextStyle: const TextStyle(color: Colors.white60, fontWeight: FontWeight.bold),
                dataTextStyle: const TextStyle(color: Colors.white),
                columns: const [
                  DataColumn(label: Text('العملة')),
                  DataColumn(label: Text('الكمية المتاحة')),
                  DataColumn(label: Text('السعر الحالي')),
                  DataColumn(label: Text('القيمة (USDT)')),
                  DataColumn(label: Text('إجراء')),
                ],
                rows: holdings.map((h) {
                  return DataRow(
                    cells: [
                      DataCell(Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(h.freeQty.toStringAsFixed(6))),
                      DataCell(Text('\$${h.currentPrice.toStringAsFixed(4)}')),
                      DataCell(Text('\$${h.valueUsdt.toStringAsFixed(2)}')),
                      DataCell(
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF5252),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => widget.onSellPressed(h),
                          child: const Text('بيع فوري'),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTradeLedgerSection(TradeLedgerSummary? ledger) {
    final trades = ledger?.trades ?? [];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'سجل الصفقات المنفذة (Trade Ledger)',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (ledger != null)
                Text(
                  'صافي الربح المحقق: \$${ledger.totalRealizedPnlUsdt.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: ledger.totalRealizedPnlUsdt >= 0 ? Colors.greenAccent : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (trades.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text('لا توجد صفقات مسجلة بعد.', style: TextStyle(color: Colors.white54)),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingTextStyle: const TextStyle(color: Colors.white60, fontWeight: FontWeight.bold),
                dataTextStyle: const TextStyle(color: Colors.white),
                columns: const [
                  DataColumn(label: Text('الوقت')),
                  DataColumn(label: Text('العملة')),
                  DataColumn(label: Text('النوع')),
                  DataColumn(label: Text('السعر')),
                  DataColumn(label: Text('الكمية')),
                  DataColumn(label: Text('الإجمالي USDT')),
                ],
                rows: trades.take(20).map((t) {
                  final isBuy = t.side.toUpperCase() == 'BUY';
                  return DataRow(
                    cells: [
                      DataCell(Text(t.timestampUtc)),
                      DataCell(Text(t.symbol)),
                      DataCell(
                        Text(
                          isBuy ? 'شراء (BUY)' : 'بيع (SELL)',
                          style: TextStyle(
                            color: isBuy ? Colors.greenAccent : Colors.redAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      DataCell(Text(t.price.toStringAsFixed(4))),
                      DataCell(Text(t.quantity.toStringAsFixed(5))),
                      DataCell(Text('\$${t.usdtAmount.toStringAsFixed(2)}')),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}