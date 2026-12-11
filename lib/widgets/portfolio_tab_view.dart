import 'package:flutter/material.dart';

import '../models/portfolio_holding.dart';
import '../models/trade_record.dart';
import '../quant_theme.dart';
import 'portfolio/portfolio_holdings_table.dart';
import 'portfolio/portfolio_summary_row.dart';
import 'portfolio/position_guard_panel.dart';
import 'portfolio/trade_ledger_table.dart';
import 'workspace_heading.dart';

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
  final GlobalKey<PositionGuardPanelState> _guardKey =
      GlobalKey<PositionGuardPanelState>();

  Future<void> _handleRefreshAll() async {
    await widget.onRefreshPressed();
    await _guardKey.currentState?.loadGuardStatus();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoadingPortfolio && widget.portfolio == null) {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          decoration: QuantTheme.glassCardDecoration(),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: QuantTheme.cyan),
              SizedBox(height: 14),
              Text(
                'جاري تحميل أرصدة المحفظة وسجل الصفقات...',
                style: TextStyle(color: QuantTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WorkspaceHeading(
            title: 'المحفظة وإدارة المراكز',
            subtitle:
                'رصيد التجربة، الأصول المفتوحة وسجل التنفيذ في مكان واحد.',
            icon: Icons.account_balance_wallet_outlined,
          ),
          PositionGuardPanel(key: _guardKey),
          const SizedBox(height: 16),
          PortfolioSummaryRow(
            summary: widget.portfolio,
            onRefreshAll: _handleRefreshAll,
          ),
          const SizedBox(height: 16),
          PortfolioHoldingsTable(
            holdings: widget.portfolio?.holdings ?? [],
            onSellPressed: widget.onSellPressed,
          ),
          const SizedBox(height: 20),
          TradeLedgerTable(ledger: widget.tradeLedger),
        ],
      ),
    );
  }
}