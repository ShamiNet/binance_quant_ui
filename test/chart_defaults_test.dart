import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/chart_defaults.dart';
import 'package:binance_quant_ui/services/dashboard_tabs.dart';
import 'package:binance_quant_ui/screens/dashboard_screen.dart';
import 'package:binance_quant_ui/widgets/inspection/chart_defaults_dialog.dart';

class MemoryDefaults extends ChartDefaultsStore {
  ChartDefaults value = const ChartDefaults(
    symbol: 'ETH/USDT',
    timeframe: '4h',
  );
  @override
  Future<ChartDefaults> load() async => value;
  @override
  Future<void> save(ChartDefaults defaults) async {
    value = defaults;
  }
}

class MemoryTabs extends DashboardTabsStore {
  @override
  Future<List<int>> load() async => List.of(DashboardTabs.defaults);
}

void main() {
  test(
    'saved defaults survive new store instance and can be replaced',
    () async {
      final folder = await Directory.systemTemp.createTemp('quant-defaults-');
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/chart.json');
      final store = ChartDefaultsStore(file: file);
      await store.save(ChartDefaults.validated(' eth ', '4h'));
      expect((await ChartDefaultsStore(file: file).load()).symbol, 'ETH/USDT');
      expect(ChartDefaults.validated('BTCUSDT', '5m').symbol, 'BTC/USDT');
      await store.save(ChartDefaults.validated('BTC/USDT', '1d'));
      expect((await ChartDefaultsStore(file: file).load()).timeframe, '1d');
      await file.writeAsString('invalid json');
      expect((await store.load()).symbol, 'SOL/USDT');
      expect(
        () => ChartDefaults.validated('BTC/USDT:USDT', '4h'),
        throwsFormatException,
      );
      expect(
        () => ChartDefaults.validated('BTC', 'unsupported'),
        throwsFormatException,
      );
    },
  );
  testWidgets('dashboard restores saved symbol before startup', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          defaultsStore: MemoryDefaults(),
          tabsStore: MemoryTabs(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = DefaultTabController.of(
      tester.element(find.byType(TabBar)),
    );
    controller.animateTo(1);
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.any((field) => field.controller?.text == 'ETH/USDT'), isTrue);
    expect(find.text('إعدادات البداية'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('settings dialog validates and saves the chosen symbol', (
    tester,
  ) async {
    final store = MemoryDefaults();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChartDefaultsDialog(initial: store.value, store: store),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const Key('default-symbol')),
      'BTC/USDT:USDT',
    );
    await tester.tap(find.text('حفظ الافتراضي'));
    await tester.pump();
    expect(find.textContaining('أدخل عملة Spot'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('default-symbol')), 'sol');
    await tester.tap(find.text('حفظ الافتراضي'));
    await tester.pumpAndSettle();
    expect(store.value.symbol, 'SOL/USDT');
    expect(store.value.timeframe, '4h');
  });
}
