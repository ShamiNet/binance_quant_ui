DateTime? _localEpoch(Object? value) {
  if (value is! num || !value.isFinite || value < 0) return null;
  final upperBound =
      DateTime.utc(9999, 12, 31).millisecondsSinceEpoch /
      Duration.millisecondsPerSecond;
  if (value > upperBound) return null;
  try {
    return DateTime.fromMillisecondsSinceEpoch(
      (value * Duration.millisecondsPerSecond).round(),
      isUtc: true,
    ).toLocal();
  } on RangeError {
    return null;
  }
}

class AutoTrainingStatus {
  final List<TrainingFrame> frames;
  final bool legacy;
  final DateTime? heartbeatAt;
  AutoTrainingStatus(this.frames, {this.legacy = false, this.heartbeatAt});

  factory AutoTrainingStatus.fromJson(Map<String, dynamic> json) {
    final presentation = json['presentation'];
    final frames = presentation is Map ? presentation['frames'] : null;
    if (frames is List) {
      final heartbeat = presentation['heartbeat_at'];
      return AutoTrainingStatus(
        frames
            .whereType<Map>()
            .map((f) => TrainingFrame(Map<String, dynamic>.from(f)))
            .toList(),
        heartbeatAt: _localEpoch(heartbeat),
      );
    }
    return AutoTrainingStatus(
      ['1m', '5m', '15m', '1h', '4h', '1d']
          .map(
            (frame) => TrainingFrame({'timeframe': frame, 'phase': 'unknown'}),
          )
          .toList(),
      legacy: true,
    );
  }
}

class TrainingFrame {
  final Map<String, dynamic> data;
  TrainingFrame(this.data);
  String get timeframe => data['timeframe']?.toString() ?? '—';
  String get phase => data['phase']?.toString() ?? 'unknown';
  String? get decision => data['decision']?.toString();
  List<String> get currentReasonCodes => data['current_reason_codes'] is List
      ? (data['current_reason_codes'] as List).map((v) => v.toString()).toList()
      : [];
  DateTime? _date(String key) => _localEpoch(data[key]);

  DateTime? get nextEligibleAt => _date('next_eligible_at');
  DateTime? get validationReadyAt => _date('validation_ready_at');
  DateTime? get lastAttemptAt => _date('last_attempt_at');
  DateTime? get lastCompletedAt => _date('last_completed_at');
  List<String> get reasonCodes => (data['reason_codes'] is List)
      ? (data['reason_codes'] as List).map((v) => v.toString()).toList()
      : [];
  Map<String, dynamic> _metrics(String key) =>
      data[key] is Map ? Map<String, dynamic>.from(data[key]) : {};
  Map<String, dynamic> get candidateMetrics => _metrics('candidate_metrics');
  Map<String, dynamic> get incumbentMetrics => _metrics('incumbent_metrics');
}
