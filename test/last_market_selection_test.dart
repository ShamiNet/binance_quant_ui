import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/screens/dashboard_screen.dart';
import 'package:binance_quant_ui/services/chart_defaults.dart';
import 'package:binance_quant_ui/services/dashboard_tabs.dart';
import 'package:binance_quant_ui/widgets/market_selection_menus.dart';

class SelectionStore extends ChartDefaultsStore {
  ChartDefaults value = const ChartDefaults(
    symbol: 'ETH/USDT',
    timeframe: '4h',
  );
  final writes = <ChartDefaults>[];
  Completer<void>? firstWrite;
  Completer<ChartDefaults>? initialLoad;
  @override
  Future<ChartDefaults> load() async =>
      initialLoad == null ? value : await initialLoad!.future;
  @override
  Future<void> save(ChartDefaults choice) async {
    writes.add(choice);
    if (writes.length == 1 && firstWrite != null) await firstWrite!.future;
    value = choice;
  }
}

class SelectionTabs extends DashboardTabsStore {
  @override
  Future<List<int>> load() async => List.of(DashboardTabs.defaults);
}

void main() {
  Future<void> open(WidgetTester tester, SelectionStore store) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(defaultsStore: store, tabsStore: SelectionTabs()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String menu, String value) async {
    await tester.tap(find.byTooltip(menu).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, value));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'confirmed coin and frame restore in both top menus after reopening, even offline',
    (tester) async {
      final store = SelectionStore();
      await open(tester, store);
      await choose(tester, 'اختيار العملة', 'BTC/USDT');
      await choose(tester, 'اختيار الفريم', '15m');
      expect(store.value.symbol, 'BTC/USDT');
      expect(store.value.timeframe, '15m');
      await tester.pumpWidget(const SizedBox());
      await open(tester, store);
      final menus = tester.widgetList<MarketSelectionMenus>(
        find.byType(MarketSelectionMenus),
      );
      expect(
        menus.every(
          (m) => m.symbolController.text == 'BTC/USDT' && m.timeframe == '15m',
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('a slow old write cannot replace the last rapid selection', (
    tester,
  ) async {
    final store = SelectionStore()..firstWrite = Completer<void>();
    await open(tester, store);
    await choose(tester, 'اختيار العملة', 'BTC/USDT');
    await choose(tester, 'اختيار العملة', 'SOL/USDT');
    await choose(tester, 'اختيار الفريم', '5m');
    expect(store.writes.length, 1);
    store.firstWrite!.complete();
    await tester.pumpAndSettle();
    expect(store.writes.length, 3);
    expect(store.value.symbol, 'SOL/USDT');
    expect(store.value.timeframe, '5m');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'late startup restoration cannot overwrite a choice made during loading',
    (tester) async {
      final store = SelectionStore()..initialLoad = Completer<ChartDefaults>();
      await open(tester, store);
      await choose(tester, 'اختيار العملة', 'BTC/USDT');
      store.initialLoad!.complete(
        const ChartDefaults(symbol: 'ETH/USDT', timeframe: '4h'),
      );
      await tester.pumpAndSettle();
      final menus = tester.widgetList<MarketSelectionMenus>(
        find.byType(MarketSelectionMenus),
      );
      expect(menus.every((m) => m.symbolController.text == 'BTC/USDT'), isTrue);
      expect(store.value.symbol, 'BTC/USDT');
      await tester.pumpWidget(const SizedBox());
    },
  );
}
