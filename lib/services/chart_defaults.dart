import 'package:flutter/foundation.dart' show kIsWeb;

import 'browser_preferences_stub.dart'
    if (dart.library.js_interop) 'browser_preferences_web.dart';

import 'dart:convert';
import 'dart:io';

class ChartDefaults {
  static const frames = [
    '1s',
    '5s',
    '15s',
    '30s',
    '1m',
    '5m',
    '15m',
    '1h',
    '4h',
    '1d',
  ];
  final String symbol;
  final String timeframe;
  const ChartDefaults({this.symbol = 'SOL/USDT', this.timeframe = '1h'});

  factory ChartDefaults.validated(String symbol, String timeframe) {
    var normalized = symbol.trim().toUpperCase();
    if (!normalized.contains('/') &&
        normalized.endsWith('USDT') &&
        normalized.length > 4) {
      normalized = normalized.substring(0, normalized.length - 4);
    }
    if (!normalized.contains('/')) normalized = '$normalized/USDT';
    if (!RegExp(r'^[A-Z\d]{2,20}/USDT$').hasMatch(normalized) ||
        !frames.contains(timeframe)) {
      throw const FormatException('أدخل عملة Spot مقابل USDT وفريماً صالحاً.');
    }
    return ChartDefaults(symbol: normalized, timeframe: timeframe);
  }
}

class ChartDefaultsStore {
  final File? file;
  ChartDefaultsStore({File? file}) : file = file ?? _userFile();
  static File? _userFile() {
    if (kIsWeb) return null;
    final folder = Platform.environment['LOCALAPPDATA'];
    return folder == null || folder.isEmpty
        ? null
        : File('$folder/QuantAI/chart_defaults.json');
  }

  Future<ChartDefaults> load() async {
    try {
      final data = jsonDecode(
        kIsWeb
            ? (readBrowserPreference('chart_defaults') ?? '{}')
            : await file!.readAsString(),
      ) as Map<String, dynamic>;
      return ChartDefaults.validated(
        data['symbol'] as String,
        data['timeframe'] as String,
      );
    } catch (_) {
      return const ChartDefaults();
    }
  }

  Future<void> save(ChartDefaults defaults) async {
    final checked = ChartDefaults.validated(
      defaults.symbol,
      defaults.timeframe,
    );
    if (kIsWeb) {
      writeBrowserPreference(
        'chart_defaults',
        jsonEncode({'symbol': checked.symbol, 'timeframe': checked.timeframe}),
      );
      return;
    }
    final target = file;
    if (target == null) {
      throw const FileSystemException('تعذر تحديد مجلد إعدادات المستخدم.');
    }
    await target.parent.create(recursive: true);
    final temporary = File(
      '${target.path}.$pid.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temporary.writeAsString(
      jsonEncode({'symbol': checked.symbol, 'timeframe': checked.timeframe}),
      flush: true,
    );
    await temporary.rename(target.path);
  }
}
