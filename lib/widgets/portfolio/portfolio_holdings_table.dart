import 'package:flutter/material.dart';

import '../../models/portfolio_holding.dart';
import '../info_explain_box.dart';
import '../inspection/inspection_formatters.dart';

class PortfolioHoldingsTable extends StatefulWidget {
  final List<PortfolioHolding> holdings;
  final ValueChanged<PortfolioHolding> onSellPressed;

  const PortfolioHoldingsTable({
    super.key,
    required this.holdings,
    required this.onSellPressed,
  });

  @override
  State<PortfolioHoldingsTable> createState() => _PortfolioHoldingsTableState();
}

class _PortfolioHoldingsTableState extends State<PortfolioHoldingsTable> {
  final TextEditingController _searchController = TextEditingController();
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allHoldings = widget.holdings;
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

    final visibleHoldings = _showAllHoldings
        ? filtered
        : filtered.take(15).toList();

    return InfoExplainBox(
      title: 'جدول الأصول الفورية المفتوحة (Spot Holdings)',
      benefit: 'يعرض جميع العملات الموجودة في محفظتك حالياً مع كميتها وسعرها اللحظي وقيمتها بالدولار.',
      howToUse: 'استخدم مربع البحث للوصول السريع لأي عملة، أو اضغط (بيع فوري) لتحويلها إلى USDT.',
      accentColor: Colors.amberAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 19, 32, 49),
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
                      color: Color.fromARGB(255, 243, 192, 91),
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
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
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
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
                                        color: const Color.fromARGB(255, 243, 192, 91)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        h.asset,
                                        style: const TextStyle(
                                          color: Color.fromARGB(255, 243, 192, 91),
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
                                Text('\$${formatCryptoPrice(h.currentPrice)}'),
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
                                  icon: const Icon(
                                    Icons.sell_outlined,
                                    size: 15,
                                  ),
                                  label: const Text(
                                    'بيع فوري',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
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
                      _showAllHoldings ? Icons.expand_less : Icons.expand_more,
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
}
