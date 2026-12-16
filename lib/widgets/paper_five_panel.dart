import 'package:flutter/material.dart';

class PaperFivePanel extends StatelessWidget {
  final bool isTrackingEnabled;
  final bool isAutoTradeEnabled;
  final ValueChanged<bool> onTrackingChanged;
  final ValueChanged<bool> onAutoTradeChanged;
  final VoidCallback onRefresh;

  final double availableBalance;
  final double portfolioValue;
  final double todayPnl;
  final DateTime lastCheckUtc;
  final int closedTrades;
  final int winningTrades;
  final double netPnl;
  final double totalFees;
  final List<CoinWatchStatus> coins;

  const PaperFivePanel({
    super.key,
    required this.isTrackingEnabled,
    required this.isAutoTradeEnabled,
    required this.onTrackingChanged,
    required this.onAutoTradeChanged,
    required this.onRefresh,
    required this.availableBalance,
    required this.portfolioValue,
    required this.todayPnl,
    required this.lastCheckUtc,
    required this.closedTrades,
    required this.winningTrades,
    required this.netPnl,
    required this.totalFees,
    required this.coins,
  });

  static const _bgCard = Color(0xFF0E1726);
  static const _bgChip = Color(0xFF152238);
  static const _borderSubtle = Color(0xFF1E2D45);
  static const _accentTeal = Color(0xFF2DD4BF);
  static const _textPrimary = Color(0xFFF1F5F9);
  static const _textSecondary = Color(0xFF94A3B8);

  String _formatCleanUtc(DateTime dt) {
    final u = dt.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year}-${two(u.month)}-${two(u.day)} UTC ${two(u.hour)}:${two(u.minute)}:${two(u.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. العنوان الرئيسي
          const Text(
            'تجربة 5 دقائق • 25 USDT مستقلة',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'BTC / ETH / SOL • شراء وبيع افتراضي فقط • بيانات Binance الحقيقية',
            style: TextStyle(color: _textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 14),

          // 2. قسم القواعد + مفاتيح التشغيل (متجاوب حسب عرض الشاشة)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final rulesCard = _buildRulesCard();
              final controlsCard = _buildControlsCard();

              if (isWide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 7, child: rulesCard),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: controlsCard),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  controlsCard,
                  const SizedBox(height: 12),
                  rulesCard,
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // 3. شريط مؤشرات المحفظة والأداء (KPI Strip)
          _buildMetricsStrip(),
          const SizedBox(height: 14),

          // 4. بطاقات مراقبة العملات
          ...coins.map(
            (coin) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CoinWatchCard(coin: coin),
            ),
          ),
          const SizedBox(height: 8),

          // 5. شريط الإجراءات والتنبيه السفلي
          Row(
            children: [
              const Expanded(
                child: Text(
                  'المحفظة منفصلة عن تجربة 15m وعن الحساب الحقيقي. لا يوجد تنفيذ حقيقي ولا ضمان ربح.',
                  style: TextStyle(color: _textSecondary, fontSize: 11.5),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('تحديث'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _textPrimary,
                  backgroundColor: _bgCard,
                  side: const BorderSide(color: _borderSubtle),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRulesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderSubtle),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _RuleRow(
            icon: Icons.balance_rounded,
            title: 'القواعد الفنية',
            chips: [
              'اتجاه EMA20/50 (15m, 5m)',
              'ارتداد EMA20 أو اختراق 12 شمعة',
              'الحجم ≥ 1.2× المتوسط',
              'شموع مغلقة فقط',
            ],
          ),
          SizedBox(height: 10),
          _RuleRow(
            icon: Icons.shield_outlined,
            title: 'إدارة المخاطر والرسوم',
            chips: [
              'رسوم 0.1% • انزلاق 0.05% لكل جهة',
              'حد الصفقة: 10 USDT',
              'مخاطرة مستهدفة: 0.25 USDT',
              'حد خسارة يومي: 0.75 USDT (UTC)',
            ],
          ),
          SizedBox(height: 10),
          _RuleRow(
            icon: Icons.track_changes_rounded,
            title: 'الوقف والهدف',
            chips: [
              'وقف: 1.2 × ATR',
              'هدف: ضعف مسافة الوقف',
              'خروج زمني: ساعة واحدة',
              'تهدئة: 15 دقيقة',
              'متابعة: كل 10 ثوانٍ',
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderSubtle),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _SwitchRow(
            label: 'تشغيل البحث والمتابعة',
            value: isTrackingEnabled,
            onChanged: onTrackingChanged,
          ),
          const Divider(color: _borderSubtle, height: 18),
          _SwitchRow(
            label: 'الشراء والبيع الآلي الافتراضي',
            value: isAutoTradeEnabled,
            onChanged: onAutoTradeChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsStrip() {
    final pnlColor = netPnl > 0
        ? const Color(0xFF10B981)
        : (netPnl < 0 ? const Color(0xFFEF4444) : _textPrimary);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderSubtle),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 12,
        spacing: 20,
        children: [
          _StatItem(
            label: 'الرصيد المتاح',
            value: '${availableBalance.toStringAsFixed(4)} USDT',
          ),
          _StatItem(
            label: 'قيمة المحفظة',
            value: '${portfolioValue.toStringAsFixed(4)} USDT',
          ),
          _StatItem(
            label: 'آخر متابعة',
            value: _formatCleanUtc(lastCheckUtc),
            isLtr: true,
          ),
          _StatItem(
            label: 'الصفقات المغلقة / الرابحة',
            value: '$closedTrades  /  $winningTrades',
            valueColor: winningTrades > 0 ? const Color(0xFF10B981) : _textPrimary,
          ),
          _StatItem(
            label: 'الصافي (آخر 75 صفقة)',
            value: '${netPnl.toStringAsFixed(4)} USDT',
            valueColor: pnlColor,
          ),
          _StatItem(
            label: 'الرسوم',
            value: '${totalFees.toStringAsFixed(4)} USDT',
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> chips;

  const _RuleRow({
    required this.icon,
    required this.title,
    required this.chips,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 155,
          child: Row(
            children: [
              Icon(icon, size: 15, color: const Color(0xFF94A3B8)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: chips
                .map(
                  (text) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: PaperFivePanel._bgChip,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: PaperFivePanel._borderSubtle,
                      ),
                    ),
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFF1F5F9),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: PaperFivePanel._accentTeal,
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isLtr;

  const _StatItem({
    required this.label,
    required this.value,
    this.valueColor,
    this.isLtr = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PaperFivePanel._textSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textDirection: isLtr ? TextDirection.ltr : null,
          style: TextStyle(
            color: valueColor ?? PaperFivePanel._textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class CoinWatchStatus {
  final String symbol;
  final String statusText; // مثل: 'waiting' أو 'active'
  final String reason;
  final Color badgeColor;
  final IconData icon;

  const CoinWatchStatus({
    required this.symbol,
    required this.statusText,
    required this.reason,
    this.badgeColor = const Color(0xFFF59E0B),
    this.icon = Icons.currency_bitcoin_rounded,
  });
}

class _CoinWatchCard extends StatelessWidget {
  final CoinWatchStatus coin;

  const _CoinWatchCard({required this.coin});

  @override
  Widget build(BuildContext context) {
    final isWaiting = coin.statusText.toLowerCase() == 'waiting';
    final badgeColor =
        isWaiting ? const Color(0xFFF59E0B) : const Color(0xFF10B981);
    final badgeLabel =
        isWaiting ? 'انتظار • Waiting' : 'نشط • ${coin.statusText}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: PaperFivePanel._bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PaperFivePanel._borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: badgeColor.withValues(alpha: 0.16),
                child: Icon(coin.icon, size: 15, color: badgeColor),
              ),
              const SizedBox(width: 8),
              Text(
                coin.symbol,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: PaperFivePanel._textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 32),
            child: Text(
              coin.reason,
              style: const TextStyle(
                color: PaperFivePanel._textSecondary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}