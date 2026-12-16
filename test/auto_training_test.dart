import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/auto_training_status.dart';
import 'package:binance_quant_ui/widgets/auto_training_panel.dart';
import 'package:binance_quant_ui/services/auto_training_service.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('training tab follows its reordered position rather than fixed index', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DefaultTabController(
      length: 10, initialIndex: 8, child: AutoTrainingTab(tabIndex: 8),
    )));
    expect(tester.widget<AutoTrainingPanel>(find.byType(AutoTrainingPanel)).active, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('heartbeat within scheduler and training window is not stale', (
    tester,
  ) async {
    final heartbeat =
        DateTime.now()
            .subtract(const Duration(minutes: 10))
            .millisecondsSinceEpoch /
        Duration.millisecondsPerSecond;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoTrainingPanel(
            active: true,
            fetchStatus: () async => AutoTrainingStatus.fromJson({
              'presentation': {'frames': [], 'heartbeat_at': heartbeat},
            }),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.text('نبض المجدول قديم؛ قد يكون التدريب متوقفاً.'),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'legacy evaluation reason and metrics use explanatory Arabic labels',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AutoTrainingPanel(
              active: true,
              fetchStatus: () async => AutoTrainingStatus.fromJson({
                'presentation': {
                  'frames': [
                    {
                      'timeframe': '4h',
                      'phase': 'rejected',
                      'reason_codes': [
                        'invalid_or_insufficient_evaluation',
                        'average_precision',
                        'selection_count',
                        'selected_precision',
                      ],
                      'candidate_metrics': {
                        'ap': .6,
                        'precision': .7,
                        'selected': 25,
                        'samples': 125,
                        'timestamps': 121,
                      },
                    },
                  ],
                },
              }),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.textContaining('بيانات التقييم غير صالحة أو غير كافية'),
        findsOneWidget,
      );
      expect(
        find.textContaining('متوسط الإحكام لم يجتز شروط الاعتماد'),
        findsOneWidget,
      );
      expect(
        find.textContaining('عدد العينات المختارة غير كافٍ'),
        findsOneWidget,
      );
      expect(
        find.textContaining('إحكام العينات المختارة لم يجتز شروط الاعتماد'),
        findsOneWidget,
      );
      expect(find.text('متوسط الإحكام'), findsOneWidget);
      expect(find.text('0.6'), findsOneWidget);
      expect(find.text('عدد العينات'), findsOneWidget);
      expect(find.text('125'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'timed out transport is closed and injected transport never reused',
    (tester) async {
      ApiCredentials.apiToken = 'test-session';
      addTearDown(() => ApiCredentials.apiToken = '');
      final transport = _PendingClient();
      final service = AutoTrainingService(
        client: transport,
        baseUrl: 'https://quant.example/quant',
      );
      addTearDown(service.close);
      final result = service.fetch();
      final assertion = expectLater(result, throwsA(isA<TimeoutException>()));
      await tester.pump(const Duration(seconds: 9));
      await assertion;
      expect(transport.closed, isTrue);
      expect(transport.activeRequests, 0);
      await expectLater(service.fetch(), throwsStateError);
      expect(transport.requests, 1);
    },
  );
  test('invalid epochs remain unavailable without throwing', () {
    for (final epoch in [-1, -1e99, 1e99, double.nan, double.infinity]) {
      final status = AutoTrainingStatus.fromJson({
        'presentation': {
          'heartbeat_at': epoch,
          'frames': [
            {
              'timeframe': '4h',
              'next_eligible_at': epoch,
              'validation_ready_at': epoch,
              'last_attempt_at': epoch,
              'last_completed_at': epoch,
            },
          ],
        },
      });
      expect(status.heartbeatAt, isNull);
      final frame = status.frames.single;
      expect(frame.nextEligibleAt, isNull);
      expect(frame.validationReadyAt, isNull);
      expect(frame.lastAttemptAt, isNull);
      expect(frame.lastCompletedAt, isNull);
    }
  });

  test('keeps completed evidence distinct from next eligibility', () {
    final status = AutoTrainingStatus.fromJson({
      'presentation': {
        'frames': [
          {
            'timeframe': '4h',
            'phase': 'waiting_validation',
            'next_eligible_at': 12,
            'validation_ready_at': 24,
            'decision': 'rejected',
            'reason_codes': ['insufficient_history'],
            'candidate_metrics': {'win_rate': .6},
          },
        ],
      },
    });
    expect(
      status.frames.single.nextEligibleAt!.isBefore(
        status.frames.single.validationReadyAt!,
      ),
      isTrue,
    );
    expect(status.frames.single.decision, 'rejected');
    expect(status.frames.single.reasonCodes, ['insufficient_history']);
    expect(status.frames.single.candidateMetrics['win_rate'], .6);
  });

  testWidgets('old scheduler heartbeat is visible despite successful fetch', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoTrainingPanel(
            active: true,
            fetchStatus: () async => AutoTrainingStatus.fromJson({
              'presentation': {'frames': [], 'heartbeat_at': 1},
            }),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.text('نبض المجدول قديم؛ قد يكون التدريب متوقفاً.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  test('legacy response does not fabricate times or completed results', () {
    final status = AutoTrainingStatus.fromJson({
      'interval_seconds': 60,
      'state': {},
    });
    expect(status.frames.length, 6);
    expect(status.frames.map((f) => f.timeframe), [
      '1m',
      '5m',
      '15m',
      '1h',
      '4h',
      '1d',
    ]);
    expect(
      status.frames.every(
        (f) => f.lastCompletedAt == null && f.decision == null,
      ),
      isTrue,
    );
    expect(status.legacy, isTrue);
  });

  test('status service uses authenticated passive endpoint', () async {
    ApiCredentials.apiToken = 'test-session';
    addTearDown(() => ApiCredentials.apiToken = '');
    final service = AutoTrainingService(
      baseUrl: 'https://quant.example/quant',
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/quant/ai/auto-training/status');
        expect(request.headers['authorization'], 'Bearer test-session');
        return http.Response('{"state":{}}', 2 * 10 * 10);
      }),
    );
    addTearDown(service.close);
    expect((await service.fetch()).legacy, isTrue);
  });

  testWidgets('failure marks retained completed result stale', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoTrainingPanel(
            active: true,
            pollInterval: const Duration(seconds: 2),
            fetchStatus: () async {
              calls++;
              if (calls > 1) throw StateError('offline');
              return AutoTrainingStatus.fromJson({
                'presentation': {
                  'frames': [
                    {
                      'timeframe': '4h',
                      'phase': 'waiting',
                      'decision': 'rejected',
                    },
                  ],
                },
              });
            },
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('الإبقاء على النموذج الحالي'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('الاتصال متعذر؛ البيانات السابقة قديمة.'), findsOneWidget);
    expect(find.textContaining('الإبقاء على النموذج الحالي'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('inactive panel never polls and pending request cannot overlap', (
    tester,
  ) async {
    var calls = 0;
    final pending = Completer<AutoTrainingStatus>();
    Future<AutoTrainingStatus> fetch() {
      calls++;
      return pending.future;
    }

    Widget panel(bool active) => MaterialApp(
      home: AutoTrainingPanel(
        active: active,
        fetchStatus: fetch,
        pollInterval: const Duration(seconds: 2),
      ),
    );
    await tester.pumpWidget(panel(false));
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 0);
    await tester.pumpWidget(panel(true));
    await tester.pump(const Duration(seconds: 6));
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox());
    pending.complete(AutoTrainingStatus.fromJson({}));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

class _PendingClient extends http.BaseClient {
  bool closed = false;
  int requests = 0;
  int activeRequests = 0;
  final _pending = Completer<http.StreamedResponse>();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests++;
    activeRequests++;
    return _pending.future.whenComplete(() => activeRequests--);
  }

  @override
  void close() {
    closed = true;
    if (!_pending.isCompleted) {
      _pending.completeError(http.ClientException('transport closed'));
    }
  }
}
