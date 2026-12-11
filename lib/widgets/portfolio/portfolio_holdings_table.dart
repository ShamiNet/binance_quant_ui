import 'package:flutter/material.dart';

import '../../models/portfolio_holding.dart';
import '../../quant_theme.dart';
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
      benefit:
          'يعرض جميع العملات الموجودة في محفظتك حالياً مع كميتها وسعرها اللحظي وقيمتها بالدولار.',
      howToUse:
          'استخدم مربع البحث للوصول السريع لأي عملة، أو اضغط (بيع فوري) لتحويلها إلى USDT.',
      accentColor: QuantTheme.amber,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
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
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: QuantTheme.amber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: QuantTheme.amber.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: QuantTheme.amber,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'الأصول الفورية المفتوحة',
                      style: TextStyle(
                        color: QuantTheme.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: QuantTheme.pillBadgeDecoration(
                        QuantTheme.cyan,
                      ),
                      child: Text(
                        '${filtered.length} من ${allHoldings.length}',
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.cyan,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(
                          color: QuantTheme.textPrimary,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText: 'بحث عن عملة (مثل SOL)...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 16,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                        ),
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.trim()),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () =>
                          setState(() => _hideStablecoins = !_hideStablecoins),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: _hideStablecoins
                              ? QuantTheme.cyan.withValues(alpha: 0.14)
                              : QuantTheme.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _hideStablecoins
                                ? QuantTheme.cyan.withValues(alpha: 0.55)
                                : QuantTheme.line,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _hideStablecoins
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 15,
                              color: _hideStablecoins
                                  ? QuantTheme.cyan
                                  : QuantTheme.muted,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'إخفاء العملات المستقرة',
                              style: TextStyle(
                                color: _hideStablecoins
                                    ? QuantTheme.cyan
                                    : QuantTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (visibleHoldings.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  color: QuantTheme.background,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: const Center(
                  child: Text(
                    'لا توجد عملات مطابقة للبحث في محفظة Testnet.',
                    style: TextStyle(color: QuantTheme.muted, fontSize: 13),
                  ),
                ),
              )
            else ...[
              Container(
                decoration: BoxDecoration(
                  color: QuantTheme.background.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: QuantTheme.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: DataTable(
                          columnSpacing: 28,
                          headingRowHeight: 44,
                          dataRowMinHeight: 48,
                          dataRowMaxHeight: 54,
                          headingRowColor: WidgetStateProperty.all(
                            QuantTheme.raised,
                          ),
                          headingTextStyle: const TextStyle(
                            color: QuantTheme.muted,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          dataTextStyle: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.textPrimary,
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
                                        decoration:
                                            QuantTheme.pillBadgeDecoration(
                                              QuantTheme.amber,
                                              radius: 6,
                                              fillAlpha: 0.14,
                                              borderAlpha: 0.4,
                                            ),
                                        child: Text(
                                          h.asset,
                                          textDirection: TextDirection.ltr,
                                          style: const TextStyle(
                                            color: QuantTheme.amber,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 9),
                                      Text(
                                        h.symbol,
                                        textDirection: TextDirection.ltr,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: QuantTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    h.freeQty.toStringAsFixed(6),
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '\$${formatCryptoPrice(h.currentPrice)}',
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '\$${h.valueUsdt.toStringAsFixed(2)}',
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.emerald,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: QuantTheme.crimson,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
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
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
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
              ),
              if (filtered.length > 15) ...[
                const SizedBox(height: 12),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _showAllHoldings = !_showAllHoldings),
                    icon: Icon(
                      _showAllHoldings
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: QuantTheme.amber,
                    ),
                    label: Text(
                      _showAllHoldings
                          ? 'طي القائمة (عرض أول 15 عملة فقط)'
                          : 'عرض جميع العملات (${filtered.length} عملة)',
                      style: const TextStyle(
                        color: QuantTheme.amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: QuantTheme.amber.withValues(alpha: 0.08),
                      side: BorderSide(
                        color: QuantTheme.amber.withValues(alpha: 0.45),
                      ),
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