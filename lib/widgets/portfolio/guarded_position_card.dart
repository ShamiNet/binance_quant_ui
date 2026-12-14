import 'package:flutter/material.dart';

import '../../models/guard_status.dart';
import '../../quant_theme.dart';
import '../inspection/inspection_formatters.dart';

class GuardedPositionCard extends StatelessWidget {
  final GuardedPosition position;
  final VoidCallback onRemove;

  const GuardedPositionCard({
    super.key,
    required this.position,
    required this.onRemove,
  });

  String _formatCompactUsdt(double vol) {
    if (vol >= 1e9) return '\$${(vol / 1e9).toStringAsFixed(2)}B';
    if (vol >= 1e6) return '\$${(vol / 1e6).toStringAsFixed(1)}M';
    if (vol >= 1e3) return '\$${(vol / 1e3).toStringAsFixed(1)}K';
    return '\$${vol.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final pos = position;
    final isProfit = (pos.unrealizedPnlUsdt ?? 0) >= 0;
    final pnlColor = isProfit ? QuantTheme.emerald : QuantTheme.crimson;
    final change24hColor = (pos.change24hPct ?? 0) >= 0
        ? QuantTheme.emerald
        : QuantTheme.crimson;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pnlColor.withValues(alpha: 0.34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pos.lifecycleState != 'ACTIVE') ...[
            Text(
              pos.lifecycleState == 'CLOSING'
                  ? 'إغلاق قيد التسجيل؛ لا تكرر البيع.'
                  : 'نتيجة الإغلاق تحتاج مراجعة؛ البيع التلقائي معلّق لهذا المركز.',
              style: const TextStyle(color: QuantTheme.amber),
            ),
            const SizedBox(height: 8),
          ],
          // الصف الأول: العملة، الشارات النشطة، والربح/الخسارة العائمة
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 7,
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
                        pos.symbol,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: QuantTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    if (pos.timeframe != null && pos.timeframe!.isNotEmpty)
                      _badge(
                        pos.strategyRevision > 0
                            ? '${pos.timeframe} • v${pos.strategyRevision}'
                            : pos.timeframe!,
                        QuantTheme.cyan,
                      ),
                    if (pos.elapsedHuman.isNotEmpty)
                      _badge(
                        'المدة: ${pos.elapsedHuman}',
                        QuantTheme.textSecondary,
                      ),
                    if (pos.riskRewardRatio > 0)
                      _badge(
                        'R:R 1:${pos.riskRewardRatio.toStringAsFixed(2)}',
                        QuantTheme.amber,
                      ),
                    if (pos.breakEvenTriggered)
                      _badge(
                        'Break-Even مؤمّن',
                        QuantTheme.cyan,
                        fillAlpha: 0.16,
                      )
                    else if (pos.breakEvenEnabled)
                      _badge(
                        'BE عند ${formatCryptoPrice(pos.breakEvenTriggerPrice)} (${pos.distanceToBePct.fixed(2)}%)',
                        QuantTheme.muted,
                      ),
                    if (pos.trailingStopEnabled)
                      _badge(
                        'Trailing ${pos.trailingStopPct.toStringAsFixed(1)}%',
                        QuantTheme.violet,
                        fillAlpha: 0.15,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: QuantTheme.pillBadgeDecoration(
                  pnlColor,
                  radius: 8,
                  fillAlpha: 0.15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      pos.unrealizedPnlUsdt.money(signed: true),
                      textDirection: TextDirection.ltr,
                      style: QuantTheme.tabularNumberStyle(
                        color: pnlColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      pos.unrealizedPnlPct.percent(signed: true),
                      textDirection: TextDirection.ltr,
                      style: QuantTheme.tabularNumberStyle(
                        color: pnlColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'إيقاف المراقبة لهذه العملة',
                icon: const Icon(
                  Icons.close_rounded,
                  color: QuantTheme.muted,
                  size: 18,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // الصف الثاني: شريط الموقع السعري بين SL و Entry و TP1
          _buildPriceRangeBar(pos, pnlColor),
          const SizedBox(height: 12),

          // الصف الثالث: 4 بطاقات تفصيلية للحسابات وبيانات السوق
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 920
                  ? 4
                  : constraints.maxWidth >= 500
                  ? 2
                  : 1;
              const spacing = 9.0;
              final itemWidth =
                  (constraints.maxWidth - (columns - 1) * spacing) / columns;

              final blocks = <Widget>[
                _metricBlock(
                  title: 'المركز والقيمة الحالية',
                  icon: Icons.pie_chart_outline_rounded,
                  accent: QuantTheme.cyan,
                  rows: [
                    _kvRow('الكمية', pos.quantity.toStringAsFixed(6)),
                    _kvRow(
                      'قيمة الدخول',
                      '\$${pos.entryValueUsdt.toStringAsFixed(2)}',
                    ),
                    _kvRow(
                      'القيمة الحالية',
                      pos.currentValueUsdt.money(),
                      valueColor: pnlColor,
                    ),
                  ],
                ),
                _metricBlock(
                  title: 'الأهداف والعائد المتوقع',
                  icon: Icons.flag_outlined,
                  accent: QuantTheme.emerald,
                  rows: [
                    _kvRow(
                      'TP1 (${pos.distanceToTp1Pct.fixed(2)}%)',
                      '${formatCryptoPrice(pos.takeProfit1)} (+\$${pos.potentialProfitTp1Usdt.toStringAsFixed(2)})',
                      valueColor: QuantTheme.emerald,
                    ),
                    _kvRow(
                      'TP2 (${pos.distanceToTp2Pct.fixed(2)}%)',
                      '${formatCryptoPrice(pos.takeProfit2)} (+\$${pos.potentialProfitTp2Usdt.toStringAsFixed(2)})',
                      valueColor: QuantTheme.cyan,
                    ),
                    _kvRow(
                      'تقدم المسار',
                      '${pos.rangeProgressPct.fixed(1)}% نحو TP1',
                    ),
                  ],
                ),
                _metricBlock(
                  title: 'إدارة الوقف وتتبّع القمة',
                  icon: Icons.security_rounded,
                  accent: QuantTheme.amber,
                  rows: [
                    _kvRow(
                      'SL المحدّث (${pos.distanceToSlPct.fixed(2)}%)',
                      formatCryptoPrice(pos.stopLoss),
                      valueColor: QuantTheme.amber,
                    ),
                    _kvRow(
                      'أعلى قمة (+${pos.maxRunupPct.fixed(2)}%)',
                      '${(pos.highestPrice == null ? 'غير متاح' : formatCryptoPrice(pos.highestPrice!))} (-${pos.drawdownFromPeakPct.fixed(2)}%)',
                    ),
                    _kvRow(
                      pos.lockedProfitUsdt > 0
                          ? 'الربح المؤمّن'
                          : 'المخاطرة عند SL',
                      pos.lockedProfitUsdt > 0
                          ? '+\$${pos.lockedProfitUsdt.toStringAsFixed(2)}'
                          : '\$${pos.atRiskUsdt.toStringAsFixed(2)}',
                      valueColor: pos.lockedProfitUsdt > 0
                          ? QuantTheme.emerald
                          : QuantTheme.crimson,
                    ),
                  ],
                ),
                _metricBlock(
                  title: 'بيانات السوق اللحظية (24س)',
                  icon: Icons.candlestick_chart_outlined,
                  accent: QuantTheme.violet,
                  rows: [
                    _kvRow(
                      'تغير 24س',
                      pos.change24hPct.percent(signed: true),
                      valueColor: change24hColor,
                    ),
                    _kvRow(
                      'نطاق 24س',
                      (pos.high24h ?? 0) > 0
                          ? '${(pos.low24h == null ? 'غير متاح' : formatCryptoPrice(pos.low24h!))} - ${(pos.high24h == null ? 'غير متاح' : formatCryptoPrice(pos.high24h!))}'
                          : '--',
                    ),
                    _kvRow(
                      'السيولة / السبريد',
                      (pos.quoteVolume24h ?? 0) > 0
                          ? '${_formatCompactUsdt(pos.quoteVolume24h!)} | ${pos.spreadPct.fixed(3)}%'
                          : '--',
                    ),
                  ],
                ),
              ];

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final b in blocks) SizedBox(width: itemWidth, child: b),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRangeBar(GuardedPosition pos, Color pnlColor) {
    if (pos.rangeProgressPct == null) {
      return const Text(
        'السعر الحالي وتقدم المسار: غير متاح',
        style: TextStyle(color: QuantTheme.muted),
      );
    }
    final progress = ((pos.rangeProgressPct ?? 0) / (10.0 * 10)).clamp(
      0.0,
      1.0,
    );
    final entryPos = (pos.entryMarkerPct / (10.0 * 10)).clamp(0.05, 0.95);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: QuantTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SL: ${formatCryptoPrice(pos.stopLoss)}',
                textDirection: TextDirection.ltr,
                style: QuantTheme.tabularNumberStyle(
                  color: QuantTheme.crimson,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'الدخول: ${formatCryptoPrice(pos.entryPrice)}  •  الحالي: ${(pos.lastPrice == null ? 'غير متاح' : formatCryptoPrice(pos.lastPrice!))}',
                textDirection: TextDirection.ltr,
                style: QuantTheme.tabularNumberStyle(
                  color: QuantTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'TP1: ${formatCryptoPrice(pos.takeProfit1)}',
                textDirection: TextDirection.ltr,
                style: QuantTheme.tabularNumberStyle(
                  color: QuantTheme.emerald,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final dotLeft = (w * progress - 6).clamp(0.0, w - 12);
              final entryLeft = (w * entryPos - 1).clamp(0.0, w - 2);

              return SizedBox(
                height: 14,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // الخلفية الكاملة للمسار
                    Container(
                      height: 6,
                      width: w,
                      decoration: BoxDecoration(
                        color: QuantTheme.raised,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    // شريط التقدم حتى السعر الحالي
                    Container(
                      height: 6,
                      width: w * progress,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            QuantTheme.crimson.withValues(alpha: 0.75),
                            QuantTheme.amber.withValues(alpha: 0.85),
                            pnlColor,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    // مؤشر نقطة الدخول
                    Positioned(
                      left: entryLeft,
                      child: Container(
                        width: 2.5,
                        height: 12,
                        color: QuantTheme.amber,
                      ),
                    ),
                    // مؤشر السعر الحالي
                    Positioned(
                      left: dotLeft,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: pnlColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: QuantTheme.background,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: pnlColor.withValues(alpha: 0.6),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _metricBlock({
    required String title,
    required IconData icon,
    required Color accent,
    required List<Widget> rows,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: QuantTheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ...rows,
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(color: QuantTheme.muted, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: QuantTheme.tabularNumberStyle(
              color: valueColor ?? QuantTheme.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color, {double fillAlpha = 0.11}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: QuantTheme.pillBadgeDecoration(
        color,
        radius: 7,
        fillAlpha: fillAlpha,
      ),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: QuantTheme.tabularNumberStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
