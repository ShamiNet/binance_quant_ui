import 'dart:async';
import 'package:flutter/material.dart';
import '../models/portfolio_holding.dart';
import '../models/trade_record.dart';
import '../services/quant_api_service.dart';
import 'info_explain_box.dart';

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
  final TextEditingController _searchController = TextEditingController();

  bool _guardEnabled = true;
  List<dynamic> _guardedPositions = [];
  List<dynamic> _guardLogs = [];
  Timer? _guardTimer;

  String _searchQuery = '';
  bool _hideStablecoins = true;
  bool _showAllHoldings = false;

  static const Set<String> _stableAssets = {
    'USDC',
    'TUSD',
    'FDUSD',
    'BUSD',
    'DAI',
    'USDP',
    'USDE',
  };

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
    _searchController.dispose();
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

  String _formatPrice(double price) {
    if (price >= 1000) return price.toStringAsFixed(2);
    if (price >= 1) return price.toStringAsFixed(4);
    if (price >= 0.01) return price.toStringAsFixed(5);
    return price.toStringAsFixed(7);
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
          _buildPortfolioSummaryRow(summary),
          const SizedBox(height: 16),
          _buildHoldingsSection(summary),
          const SizedBox(height: 20),
          _buildTradeLedgerSection(ledger),
        ],
      ),
    );
  }

  Widget _buildPositionGuardPanel() {
    return InfoExplainBox(
      title: 'مراقب الصفقات وإدارة المخاطر الآلي (Position Guard)',
      benefit:
          'يراقب صفقاتك المفتوحة في الخلفية كل 4 ثوانٍ لحماية أرباحك وتقليل خسائرك تلقائياً دون تدخل يدوي.',
      howToUse:
          'اترك المفتاح مفعلاً؛ عند شراء أي عملة من المنصة سينقل النظام وقف الخسارة إلى نقطة التعادل (Break-Even) ثم يلاحق الأرباح (Trailing Stop) ويغلق الصفقة عند تحقق الهدف.',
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InfoExplainBox(
                  title: 'تشغيل / إيقاف الحماية الآلية',
                  benefit: 'يتحكم في تفعيل المراقبة التلقائية للصفقات في الخلفية.',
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                final pnl = (pos['unrealized_pnl_pct'] as num?)?.toDouble() ?? 0.0;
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
                        'دخول: ${_formatPrice(entry)}  |  حالي: ${_formatPrice(last)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        'SL المحدّث: ${_formatPrice(sl)}  |  TP1: ${_formatPrice(tp1)}',
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                      ),
                      if (beTriggered)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.cyan.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Break-Even مؤمّن',
                            style: TextStyle(color: Colors.cyanAccent, fontSize: 11),
                          ),
                        ),
                      if (trailingOn)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Trailing Stop',
                            style: TextStyle(color: Colors.purpleAccent, fontSize: 11),
                          ),
                        ),
                      Text(
                        '${pnl >= 0 ? '+' : ''}${pnl.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: pnl >= 0 ? Colors.greenAccent : Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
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
                    style: const TextStyle(color: Colors.tealAccent, fontSize: 11.5),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioSummaryRow(PortfolioSummary? summary) {
    return Row(
      children: [
        Expanded(
          child: InfoExplainBox(
            title: 'الرصيد المتاح (USDT)',
            benefit: 'هو الدولار الرقمي النقدي الحر الجاهز للشراء الفوري.',
            howToUse: 'يُستخدم لحساب حجم الصفقة الآمن دون المخاطرة بكل رأس المال.',
            accentColor: const Color(0xFF00E676),
            showHelpIcon: true,
            child: _summaryCard(
              title: 'الرصيد المتاح (USDT)',
              value: summary != null
                  ? '\$${summary.usdtAvailable.toStringAsFixed(2)}'
                  : '--',
              icon: Icons.payments_outlined,
              color: const Color(0xFF00E676),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InfoExplainBox(
            title: 'قيمة العملات المملوكة',
            benefit: 'إجمالي القيمة السوقية الحالية لجميع العملات الرقمية في محفظتك.',
            howToUse: 'تتغير لحظياً حسب أسعار السوق في بايننس.',
            accentColor: Colors.cyanAccent,
            showHelpIcon: true,
            child: _summaryCard(
              title: 'قيمة العملات (Assets)',
              value: summary != null
                  ? '\$${summary.assetsValueUsdt.toStringAsFixed(2)}'
                  : '--',
              icon: Icons.pie_chart_outline,
              color: Colors.cyanAccent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InfoExplainBox(
            title: 'إجمالي قيمة المحفظة',
            benefit: 'مجموع الكاش المتاح (USDT) مضافاً إليه قيمة جميع العملات المملوكة.',
            howToUse: 'يعطيك الصورة الكاملة لصافي قيمة حسابك التجريبي.',
            accentColor: const Color(0xFFF0B90B),
            showHelpIcon: true,
            child: _summaryCard(
              title: 'إجمالي المحفظة',
              value: summary != null
                  ? '\$${summary.totalPortfolioUsdt.toStringAsFixed(2)}'
                  : '--',
              icon: Icons.account_balance_wallet_outlined,
              color: const Color(0xFFF0B90B),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InfoExplainBox(
            title: 'تحديث ومزامنة المحفظة',
            benefit: 'يجلب أحدث الأرصدة والأسعار الفورية من حساب Binance Testnet.',
            howToUse: 'اضغط لتحديث الأرصدة بعد أي عملية شراء أو بيع.',
            accentColor: const Color(0xFF2962FF),
            child: Container(
              height: 86,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF151C2B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'عدد الأصول',
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary != null ? '${summary.holdings.length}' : '0',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await widget.onRefreshPressed();
                      await _loadGuardStatus();
                    },
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('تحديث'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2962FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      height: 86,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHoldingsSection(PortfolioSummary? summary) {
    final allHoldings = summary?.holdings ?? [];
    final filtered = allHoldings.where((h) {
      if (_hideStablecoins && _stableAssets.contains(h.asset.toUpperCase())) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toUpperCase();
        if (!h.symbol.toUpperCase().contains(q) &&
            !h.asset.toUpperCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    final visibleHoldings =
        _showAllHoldings ? filtered : filtered.take(15).toList();

    return InfoExplainBox(
      title: 'جدول الأصول الفورية المفتوحة (Spot Holdings)',
      benefit:
          'يعرض جميع العملات الموجودة في محفظتك حالياً مع كميتها وسعرها اللحظي وقيمتها بالدولار.',
      howToUse:
          'استخدم مربع البحث للوصول السريع لأي عملة، أو اضغط (بيع فوري) لتحويلها إلى USDT.',
      accentColor: Colors.amberAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF151C2B),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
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
                    const Icon(
                      Icons.account_balance_wallet,
                      color: Color(0xFFF0B90B),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'الأصول الفورية المفتوحة (${filtered.length} من ${allHoldings.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'بحث عن عملة (مثل SOL)...',
                          hintStyle: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.white54,
                            size: 18,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear,
                                    color: Colors.white54,
                                    size: 16,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFF101624),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.trim()),
                      ),
                    ),
                    FilterChip(
                      label: const Text('إخفاء العملات المستقرة'),
                      selected: _hideStablecoins,
                      onSelected: (v) => setState(() => _hideStablecoins = v),
                      selectedColor: const Color(0xFF2962FF),
                      backgroundColor: const Color(0xFF101624),
                      labelStyle: TextStyle(
                        color: _hideStablecoins ? Colors.white : Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (visibleHoldings.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'لا توجد عملات مطابقة للبحث في محفظة Testnet.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              )
            else ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        columnSpacing: 28,
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFF101624),
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        dataTextStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                        columns: const [
                          DataColumn(label: Text('العملة')),
                          DataColumn(label: Text('الكمية المتاحة')),
                          DataColumn(label: Text('السعر الحالي')),
                          DataColumn(label: Text('القيمة الإجمالية (USDT)')),
                          DataColumn(label: Text('إجراء البيع')),
                        ],
                        rows: visibleHoldings.map((h) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF0B90B)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        h.asset,
                                        style: const TextStyle(
                                          color: Color(0xFFF0B90B),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      h.symbol,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(Text(h.freeQty.toStringAsFixed(6))),
                              DataCell(
                                Text('\$${_formatPrice(h.currentPrice)}'),
                              ),
                              DataCell(
                                Text(
                                  '\$${h.valueUsdt.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.greenAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataCell(
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF5252),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () => widget.onSellPressed(h),
                                  icon: const Icon(Icons.sell_outlined, size: 15),
                                  label: const Text(
                                    'بيع فوري',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
              if (filtered.length > 15) ...[
                const SizedBox(height: 12),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _showAllHoldings = !_showAllHoldings),
                    icon: Icon(
                      _showAllHoldings
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: Colors.amberAccent,
                    ),
                    label: Text(
                      _showAllHoldings
                          ? 'طي القائمة (عرض أول 15 عملة فقط)'
                          : 'عرض جميع العملات (${filtered.length} عملة)',
                      style: const TextStyle(color: Colors.amberAccent),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.amberAccent),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTradeLedgerSection(TradeLedgerSummary? ledger) {
    final trades = ledger?.trades ?? [];
    return InfoExplainBox(
      title: 'سجل الصفقات المنفذة (Trade Ledger)',
      benefit:
          'يوثق كل عملية شراء أو بيع قمت بتنفيذها مع السعر والكمية وصافي الربح أو الخسارة المحققة.',
      howToUse:
          'راجعه باستمرار لتقييم دقة قراراتك ونسبة صفقاتك الرابحة.',
      accentColor: Colors.cyanAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF151C2B),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long,
                  color: Colors.cyanAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'سجل الصفقات المنفذة (Trade Ledger)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (ledger != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'نسبة الفوز: ${ledger.winRatePct.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (ledger.totalRealizedPnlUsdt >= 0
                              ? Colors.green
                              : Colors.red)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'صافي الربح المحقق: \$${ledger.totalRealizedPnlUsdt.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: ledger.totalRealizedPnlUsdt >= 0
                            ? Colors.greenAccent
                            : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (trades.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'لا توجد صفقات مسجلة في السجل بعد.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        columnSpacing: 26,
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFF101624),
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        dataTextStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                        columns: const [
                          DataColumn(label: Text('التوقيت (UTC)')),
                          DataColumn(label: Text('العملة')),
                          DataColumn(label: Text('نوع العملية')),
                          DataColumn(label: Text('سعر التنفيذ')),
                          DataColumn(label: Text('الكمية')),
                          DataColumn(label: Text('الإجمالي (USDT)')),
                        ],
                        rows: trades.take(25).map((t) {
                          final isBuy = t.side.toUpperCase() == 'BUY';
                          return DataRow(
                            cells: [
                              DataCell(Text(t.timestampUtc)),
                              DataCell(
                                Text(
                                  t.symbol,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (isBuy ? Colors.green : Colors.red)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isBuy ? 'شراء (BUY)' : 'بيع (SELL)',
                                    style: TextStyle(
                                      color: isBuy
                                          ? Colors.greenAccent
                                          : Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(Text('\$${_formatPrice(t.price)}')),
                              DataCell(Text(t.quantity.toStringAsFixed(5))),
                              DataCell(
                                Text('\$${t.usdtAmount.toStringAsFixed(2)}'),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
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