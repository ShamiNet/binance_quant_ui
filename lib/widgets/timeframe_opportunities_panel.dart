import 'dart:async';

import 'package:flutter/material.dart';

import '../services/quant_api_service.dart';
import 'paper_five_readiness.dart';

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
        const Text(
          'قرار فني مبني على شروط التجربة وأسعارها. الجاهزية وثقة النموذج مقياسان مختلفان، ولا تمثلان ضمان ربح. موانع السعر والمخاطرة تبقى نافذة.',
        ),
        for (final five in [false, true]) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  five ? 'فريم 5 دقائق' : 'فريم 15 دقيقة',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.onOpenTrial(five),
                child: const Text('فتح التجربة'),
              ),
            ],
          ),
          if (errors[five] != null)
            Text(errors[five]!, style: const TextStyle(color: Colors.orange)),
          if (data[five] == null)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('بانتظار بيانات المتابعة…'),
            )
          else
            PaperFiveReadiness(
              data: data[five]!,
              failed: errors.containsKey(five),
              timeframe: five ? '5m' : '15m',
              showDecision: true,
              decisionOnly: true,
            ),
        ],
      ],
    ),
  );
}
