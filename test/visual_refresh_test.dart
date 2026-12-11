import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/quant_theme.dart';
import 'package:binance_quant_ui/models/auto_training_status.dart';
import 'package:binance_quant_ui/widgets/auto_training_panel.dart';

void main() {
  testWidgets(
    'training frames share desktop rows and retain readable metrics',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: QuantTheme.dark,
          home: Scaffold(
            body: AutoTrainingPanel(
              active: true,
              fetchStatus: () async => AutoTrainingStatus.fromJson({
                'presentation': {
                  'frames': [
                    for (final frame in ['1h', '4h'])
                      {
                        'timeframe': frame,
                        'phase': 'waiting_validation',
                        'candidate_metrics': {'auc': .72},
                      },
                  ],
                },
              }),
            ),
          ),
        ),
      );
      await tester.pump();
      final first = tester.getTopLeft(find.text('1h'));
      final second = tester.getTopLeft(find.text('4h'));
      expect(first.dy, second.dy);
      expect((first.dx - second.dx).abs(), greaterThan(240));
      expect(find.text('AUC للتمييز التاريخي'), findsNWidgets(2));
      expect(find.text('0.72'), findsNWidgets(2));
      final metricRows = find.ancestor(
        of: find.text('AUC للتمييز التاريخي'),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: metricRows, matching: find.text('0.72')),
        findsNWidgets(2),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('training stacks long phase and metrics on narrow RTL view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: QuantTheme.dark,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AutoTrainingPanel(
              active: true,
              fetchStatus: () async => AutoTrainingStatus.fromJson({
                'presentation': {
                  'frames': [
                    for (final frame in ['1h', '4h'])
                      {
                        'timeframe': frame,
                        'phase': 'awaiting_future_data',
                        'candidate_metrics': {'auc': .72},
                      },
                  ],
                },
              }),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('1h')).dx,
      tester.getTopLeft(find.text('4h')).dx,
    );
    expect(
      tester.getTopLeft(find.text('4h')).dy,
      greaterThan(tester.getTopLeft(find.text('1h')).dy),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
