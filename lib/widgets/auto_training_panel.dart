import 'dart:async';

import 'package:flutter/material.dart';

import '../models/auto_training_status.dart';
import '../quant_theme.dart';
import '../services/auto_training_service.dart';
import 'workspace_heading.dart';

class AutoTrainingPanel extends StatefulWidget {
  final bool active;
  final Future<AutoTrainingStatus> Function()? fetchStatus;
  final Duration pollInterval;
  const AutoTrainingPanel({
    super.key,
    required this.active,
    this.fetchStatus,
    this.pollInterval = const Duration(seconds: 15),
  });
  @override
  State<AutoTrainingPanel> createState() => _AutoTrainingPanelState();
}

class _AutoTrainingPanelState extends State<AutoTrainingPanel>
    with WidgetsBindingObserver {
  AutoTrainingService? _service;
  Timer? _timer;
  AutoTrainingStatus? _status;
  DateTime? _updated;
  bool _busy = false, _offline = false, _foreground = true;
  bool get _active => widget.active && _foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.fetchStatus == null) _service = AutoTrainingService();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant AutoTrainingPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_active) _refresh();
  }

  Future<void> _refresh() async {
    if (!_active || _busy) return;
    _busy = true;
    try {
      final result = await (widget.fetchStatus ?? _service!.fetch)();
      if (mounted) {
        setState(() {
          _status = result;
          _updated = DateTime.now();
          _offline = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _offline = true);
    } finally {
      _busy = false;
      if (mounted && _active) {
        final interval = widget.pollInterval < const Duration(seconds: 2)
            ? const Duration(seconds: 2)
            : widget.pollInterval;
        _timer = Timer(interval, _refresh);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _service?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isStaleHeartbeat = _status?.heartbeatAt != null &&
        DateTime.now().difference(_status!.heartbeatAt!) >
            // Scheduler tick: 15 min; training timeout: 45 min; cushion: 5 min.
            const Duration(minutes: 65);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const WorkspaceHeading(
          title: 'التدريب التلقائي للنماذج',
          subtitle:
              'الأهلية للمحاولة لا تعني اكتمال بيانات التحقق. النتائج المعروضة تخص آخر قرار مكتمل؛ ليست ضماناً للربح.',
          icon: Icons.model_training_rounded,
        ),
        _buildTelemetryStrip(isStaleHeartbeat),
        if (_offline)
          _statusAlertBanner(
            icon: Icons.cloud_off_rounded,
            color: QuantTheme.crimson,
            text: 'الاتصال متعذر؛ البيانات السابقة قديمة.',
          ),
        if (isStaleHeartbeat)
          _statusAlertBanner(
            icon: Icons.warning_amber_rounded,
            color: QuantTheme.amber,
            text: 'نبض المجدول قديم؛ قد يكون التدريب متوقفاً.',
          ),
        if (_status == null && !_offline)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(20),
            decoration: QuantTheme.glassCardDecoration(),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: QuantTheme.cyan,
                  ),
                ),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'جارٍ تحميل حالة التدريب…',
                    style: TextStyle(
                      color: QuantTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_status?.legacy == true)
          _statusAlertBanner(
            icon: Icons.info_outline_rounded,
            color: QuantTheme.cyan,
            text:
                'الخادم لا يوفر تفاصيل العرض بعد؛ لا تتوفر مواعيد أو نتائج مؤكدة.',
          ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1180
                ? 3
                : constraints.maxWidth >= 760
                    ? 2
                    : 1;
            final width = (constraints.maxWidth - (columns - 1) * 18) / columns;
            return Wrap(
              spacing: 18,
              runSpacing: 18,
              children: [
                for (final frame in _status?.frames ?? <TrainingFrame>[])
                  SizedBox(width: width, child: _card(frame)),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildTelemetryStrip(bool isStaleHeartbeat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: QuantTheme.glassCardDecoration(radius: 12),
      child: Wrap(
        spacing: 18,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (_updated != null)
            _telemetryChip(
              icon: Icons.sync_rounded,
              accent: QuantTheme.cyan,
              label: 'آخر تحديث محلي:',
              value: _time(_updated),
            ),
          if (_status != null)
            _telemetryChip(
              icon: Icons.favorite_rounded,
              accent: isStaleHeartbeat ? QuantTheme.amber : QuantTheme.emerald,
              label: 'آخر نبض للمجدول:',
              value: _time(_status!.heartbeatAt),
            ),
          if (_updated == null && _status == null)
            const Text(
              'في انتظار أول استجابة من خدمة التدريب التلقائي...',
              style: TextStyle(color: QuantTheme.muted, fontSize: 12.5),
            ),
        ],
      ),
    );
  }

  Widget _telemetryChip({
    required IconData icon,
    required Color accent,
    required String label,
    required String value,
  }) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(icon, size: 15, color: accent),
        Text(
          label,
          style: const TextStyle(color: QuantTheme.muted, fontSize: 12),
        ),
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: QuantTheme.tabularNumberStyle(
            color: QuantTheme.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _statusAlertBanner({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _phaseColor(String phase) => switch (phase) {
        'training' || 'evaluating' => QuantTheme.cyan,
        'accepted' || 'promoted' => QuantTheme.emerald,
        'failed' || 'rejected' => QuantTheme.amber,
        _ => QuantTheme.muted,
      };

  Widget _card(TrainingFrame frame) {
    final phaseAccent = _phaseColor(frame.phase);
    final isRunning =
        frame.phase == 'training' || frame.phase == 'evaluating';
    final decisionColor = frame.decision == null
        ? QuantTheme.muted
        : _phaseColor(frame.decision!);

    return Container(
      decoration: QuantTheme.glassCardDecoration(
        borderColor: isRunning
            ? QuantTheme.cyan.withValues(alpha: 0.55)
            : QuantTheme.line,
        glow: isRunning,
        radius: 15,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        QuantTheme.raised,
                        QuantTheme.cyan.withValues(alpha: 0.14),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: QuantTheme.cyan.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    frame.timeframe,
                    textDirection: TextDirection.ltr,
                    style: QuantTheme.tabularNumberStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: QuantTheme.cyan,
                    ),
                  ),
                ),
                const Spacer(),
                Flexible(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: QuantTheme.pillBadgeDecoration(
                      phaseAccent,
                      fillAlpha: 0.12,
                      borderAlpha: 0.42,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: phaseAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _label(frame.phase),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: phaseAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: QuantTheme.background,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: QuantTheme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dateRow('أهلية المحاولة التالية', frame.nextEligibleAt),
                  _dateRow('جاهزية بيانات التحقق', frame.validationReadyAt),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1),
                  ),
                  _dateRow('آخر محاولة', frame.lastAttemptAt),
                  _dateRow('آخر نتيجة مكتملة', frame.lastCompletedAt),
                ],
              ),
            ),
            if (frame.currentReasonCodes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'سبب الحالة الحالية: ${frame.currentReasonCodes.map(_label).join('، ')}',
                style: const TextStyle(
                  color: QuantTheme.amber,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.55,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: decisionColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: decisionColor.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 16,
                    color: decisionColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'قرار آخر نتيجة: ${frame.decision == null ? 'غير متاح' : _label(frame.decision!)}',
                      style: TextStyle(
                        color: frame.decision == null
                            ? QuantTheme.textSecondary
                            : decisionColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (frame.reasonCodes.isEmpty)
              const Text(
                'الأسباب: غير متاحة',
                style: TextStyle(
                  color: QuantTheme.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              )
            else ...[
              const Text(
                'أسباب القرار:',
                style: TextStyle(
                  color: QuantTheme.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: frame.reasonCodes
                    .map(
                      (code) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: QuantTheme.raised,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: QuantTheme.line),
                        ),
                        child: Text(
                          _label(code),
                          style: const TextStyle(
                            color: QuantTheme.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            _metrics('المرشح', frame.candidateMetrics, QuantTheme.cyan),
            _metrics('النموذج الحالي', frame.incumbentMetrics, QuantTheme.amber),
          ],
        ),
      ),
    );
  }

  Widget _dateRow(String label, DateTime? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(color: QuantTheme.muted, fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _time(value),
              textDirection: TextDirection.ltr,
              style: QuantTheme.tabularNumberStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: value == null
                    ? QuantTheme.muted
                    : QuantTheme.textPrimary,
              ),
            ),
          ],
        ),
      );

  Widget _metrics(
    String title,
    Map<String, dynamic> metrics,
    Color accent,
  ) {
    final visibleEntries = metrics.entries
        .where((e) => e.value is num || e.value is String || e.value is bool)
        .toList();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                title,
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (visibleEntries.isEmpty)
            const Text(
              'لا توجد مقاييس مؤكدة',
              style: TextStyle(color: QuantTheme.muted, fontSize: 12),
            )
          else
            for (final entry in visibleEntries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3.5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _label(entry.key),
                        style: const TextStyle(
                          color: QuantTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${entry.value}',
                      textDirection: TextDirection.ltr,
                      style: QuantTheme.tabularNumberStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: QuantTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _time(DateTime? date) => date == null
      ? 'غير متاح'
      : '${date.year}/${date.month}/${date.day} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';

  String _label(String key) =>
      const {
        'unknown': 'غير معروف',
        'idle': 'انتظار',
        'training': 'جارٍ التدريب',
        'waiting': 'انتظار',
        'waiting_validation': 'انتظار بيانات التحقق',
        'awaiting_future_data': 'انتظار شموع التحقق المستقبلية',
        'evaluation_retry': 'إعادة محاولة التقييم',
        'superseded': 'تغير النموذج الحالي',
        'evaluating': 'جارٍ التقييم',
        'failed': 'فشلت المحاولة',
        'accepted': 'اعتماد المرشح',
        'promoted': 'اعتماد المرشح',
        'rejected': 'الإبقاء على النموذج الحالي',
        'insufficient_history': 'سجل غير كافٍ',
        'win_rate': 'نسبة الصفقات الرابحة',
        'accuracy': 'دقة التصنيف التاريخية',
        'profit_factor': 'عامل الربح',
        'net_return_pct': 'العائد الصافي ٪',
        'max_drawdown_pct': 'أقصى تراجع ٪',
        'trades': 'عدد الصفقات',
        'sharpe': 'نسبة شارب',
        'auc_floor': 'لم يجتز الحد الأدنى لـ AUC',
        'auc_improvement': 'تحسن AUC غير كافٍ',
        'average_precision': 'متوسط الإحكام لم يجتز شروط الاعتماد',
        'brier_improvement': 'تحسن مقياس Brier غير كافٍ',
        'selection_count': 'عدد العينات المختارة غير كافٍ',
        'selected_precision': 'إحكام العينات المختارة لم يجتز شروط الاعتماد',
        'brier_confidence': 'دليل Brier غير حاسم',
        'legacy_quality_details_unavailable':
            'تفاصيل جودة النتيجة القديمة غير متاحة',
        'incumbent_changed': 'تغير النموذج الحالي أثناء التحقق',
        'passed': 'اجتاز شروط الاعتماد',
        'auc': 'AUC للتمييز التاريخي',
        'brier': 'خطأ Brier الاحتمالي؛ الأقل أفضل',
        'ap': 'متوسط الإحكام',
        'precision': 'إحكام العينات المختارة',
        'selected': 'عدد العينات المختارة',
        'samples': 'عدد العينات',
        'timestamps': 'عدد الطوابع الزمنية المختلفة',
        'brier_delta_upper': 'الحد الأعلى لفارق خطأ Brier',
        'invalid_or_insufficient_evaluation':
            'بيانات التقييم غير صالحة أو غير كافية',
        'invalid_dimensions': 'أبعاد بيانات التقييم غير صالحة',
        'unaligned_samples': 'عينات التقييم غير متطابقة',
        'insufficient_samples': 'عدد عينات التقييم غير كافٍ',
        'invalid_or_insufficient_labels': 'نتائج التحقق غير صالحة أو غير كافية',
        'invalid_probabilities': 'قيم الاحتمالات غير صالحة',
        'invalid_thresholds': 'عتبات الاختيار غير صالحة',
        'insufficient_timestamps': 'التغطية الزمنية لبيانات التحقق غير كافية',
        'insufficient_future_candidates':
            'بيانات التحقق المستقبلية للمرشح غير كافية',
        'quality_gate_rejected': 'لم يجتز المرشح شروط الجودة',
        'evaluation_failed': 'تعذر إكمال التقييم',
        'training_failed': 'تعذر إكمال التدريب',
        'rolled_back': 'استُعيد النموذج السابق',
      }[key] ??
      key;
}

class AutoTrainingTab extends StatelessWidget {
  final int tabIndex;
  const AutoTrainingTab({super.key, this.tabIndex = 5});
  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => AutoTrainingPanel(
        active: controller.index == tabIndex && !controller.indexIsChanging,
      ),
    );
  }
}
