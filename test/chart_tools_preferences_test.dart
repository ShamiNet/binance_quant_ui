import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/chart_tools_preferences.dart';
import 'package:binance_quant_ui/services/live_chart_candles.dart';
import 'package:binance_quant_ui/widgets/candlestick_chart_widget.dart';
import 'package:binance_quant_ui/widgets/chart/superchart_models.dart';

void main() {
  test('hidden tool cannot remain drawn and preferences survive storage round trip', () async {
    final folder = await Directory.systemTemp.createTemp('chart-tools-');
    try {
      final store = ChartToolsStore(file: File('${folder.path}/tools.json'));
      final preferences = ChartToolsPreferences(visible: {'showMyTrades'}, enabled: {'showMyTrades': true, 'showBollinger': true});
      await store.save(preferences);
      final restored = await store.load();
      final config = restored.apply(const SuperchartConfig());
      expect(config.showMyTrades, isTrue);
      expect(config.showBollinger, isFalse);
      expect(config.showEma, isFalse);
      expect(restored.visible, {'showMyTrades'});
    } finally { await folder.delete(recursive: true); }
  });

  testWidgets('hide all keeps customization accessible and restores on a new chart', (tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemoryTools();
    Widget chart() => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CandlestickChartWidget(
      toolsStore: store, candles: parseLiveKlines([[900000, '10', '12', '9', '11', '5']], '15m'),
      entryPrice: 10, stopLoss: 9, takeProfit1: 12, takeProfit2: 13))));
    await tester.pumpWidget(chart());
    await tester.pumpAndSettle();
    await tester.tap(find.text('تنسيق المساعدات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إخفاء الكل'));
    await tester.tap(find.text('إخفاء الكل'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('Bollinger'), findsNothing);
    expect(find.text('RSI (14)'), findsNothing);
    expect(find.text('تنسيق المساعدات'), findsOneWidget);
    expect(store.value.visible, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(chart());
    await tester.pumpAndSettle();
    expect(find.text('Bollinger'), findsNothing);
    expect(find.text('تنسيق المساعدات'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

class MemoryTools extends ChartToolsStore {
  ChartToolsPreferences value = ChartToolsPreferences();
  @override
  Future<ChartToolsPreferences> load() async => value;
  @override
  Future<void> save(ChartToolsPreferences preferences) async { value = preferences; }
}
