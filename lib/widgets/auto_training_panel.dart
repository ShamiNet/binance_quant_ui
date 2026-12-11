import 'dart:async';

import 'package:flutter/material.dart';

import '../models/auto_training_status.dart';
import '../services/auto_training_service.dart';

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
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'التدريب التلقائي',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      const Text(
        'الأهلية للمحاولة لا تعني اكتمال بيانات التحقق. النتائج المعروضة تخص آخر قرار مكتمل؛ ليست ضماناً للربح.',
      ),
      if (_offline)
        const Text(
          'الاتصال متعذر؛ البيانات السابقة قديمة.',
          style: TextStyle(color: Colors.orange),
        ),
      if (_updated != null) Text('آخر تحديث محلي: ${_time(_updated)}'),
      if (_status != null)
        Text('آخر نبض للمجدول: ${_time(_status!.heartbeatAt)}'),
      if (_status?.heartbeatAt != null &&
          DateTime.now().difference(_status!.heartbeatAt!) >
              // Scheduler tick: 15 min; training timeout: 45 min; cushion: 5 min.
              const Duration(minutes: 65))
        const Text(
          'نبض المجدول قديم؛ قد يكون التدريب متوقفاً.',
          style: TextStyle(color: Colors.orange),
        ),
      if (_status == null && !_offline) const Text('جارٍ تحميل حالة التدريب…'),
      if (_status?.legacy == true)
        const Text(
          'الخادم لا يوفر تفاصيل العرض بعد؛ لا تتوفر مواعيد أو نتائج مؤكدة.',
        ),
      ...?_status?.frames.map(_card),
    ],
  );
  Widget _card(TrainingFrame frame) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${frame.timeframe} — ${_label(frame.phase)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text('أهلية المحاولة التالية: ${_time(frame.nextEligibleAt)}'),
          if (frame.currentReasonCodes.isNotEmpty)
            Text(
              'سبب الحالة الحالية: ${frame.currentReasonCodes.map(_label).join('، ')}',
            ),
          Text('جاهزية بيانات التحقق: ${_time(frame.validationReadyAt)}'),
          Text('آخر محاولة: ${_time(frame.lastAttemptAt)}'),
          Text('آخر نتيجة مكتملة: ${_time(frame.lastCompletedAt)}'),
          Text(
            'قرار آخر نتيجة: ${frame.decision == null ? 'غير متاح' : _label(frame.decision!)}',
          ),
          Text(
            'الأسباب: ${frame.reasonCodes.isEmpty ? 'غير متاحة' : frame.reasonCodes.map(_label).join('، ')}',
          ),
          _metrics('المرشح', frame.candidateMetrics),
          _metrics('النموذج الحالي', frame.incumbentMetrics),
        ],
      ),
    ),
  );
  Widget _metrics(String title, Map<String, dynamic> metrics) => Text(
    '$title: ${metrics.isEmpty ? 'لا توجد مقاييس مؤكدة' : metrics.entries.where((e) => e.value is num || e.value is String || e.value is bool).map((e) => '${_label(e.key)}: ${e.value}').join(' · ')}',
  );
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
  const AutoTrainingTab({super.key});
  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => AutoTrainingPanel(
        active: controller.index == 5 && !controller.indexIsChanging,
      ),
    );
  }
}
