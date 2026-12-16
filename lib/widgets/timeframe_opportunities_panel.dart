import 'dart:async';

import 'package:flutter/material.dart';

import '../services/quant_api_service.dart';
import 'opportunity_monitor_card.dart';

class TimeframeOpportunitiesPanel extends StatefulWidget {
  final QuantApiService api;
  final ValueChanged<bool> onOpenTrial;
  const TimeframeOpportunitiesPanel({
    super.key,
    required this.api,
    required this.onOpenTrial,
  });
  @override
  State<TimeframeOpportunitiesPanel> createState() =>
      _TimeframeOpportunitiesPanelState();
}

class _TimeframeOpportunitiesPanelState
    extends State<TimeframeOpportunitiesPanel> {
  final data = <bool, Map<String, dynamic>>{};
  final errors = <bool, String>{};
  Map<String, dynamic>? rebound;
  bool reboundFailed = false;
  Timer? timer;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (busy) return;
    busy = true;
    await Future.wait([
      () async {
        try {
          final result = await widget.api.paperFiveComparison();
          final wallet = (result['wallets'] as Map?)?['quick_rebound_3m_v1'];
          if (mounted)
            setState(() {
              rebound = wallet is Map
                  ? Map<String, dynamic>.from(wallet)
                  : null;
              reboundFailed = wallet is! Map;
            });
        } catch (_) {
          if (mounted) setState(() => reboundFailed = true);
        }
      }(),
      for (final five in [false, true])
        () async {
          try {
            final result = await widget.api.paperTrial(fiveMinute: five);
            if (mounted) {
              setState(() {
                data[five] = result;
                errors.remove(five);
              });
            }
          } catch (_) {
            if (mounted) {
              setState(
                () => errors[five] = 'تعذر تحديث البيانات؛ لا تعتمد على القرار حتى يعود الاتصال.',
              );
            }
          }
        }(),
    ]);
    busy = false;
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'فرص الفريمات • ماذا أفعل الآن؟',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        OpportunityMonitorCard(
          data: {false: data[false] ?? {}, true: data[true] ?? {}},
          failedFrames: errors.keys.toSet(),
          showRebound: true,
          reboundData: rebound,
          reboundFailed: reboundFailed,
          onOpenTrial: widget.onOpenTrial,
        ),
      ],
    ),
  );
}
