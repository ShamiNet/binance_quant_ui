import 'package:flutter/foundation.dart' show kIsWeb;
import 'browser_preferences_stub.dart' if (dart.library.js_interop) 'browser_preferences_web.dart';
import 'dart:convert';
import 'dart:io';
import '../widgets/chart/superchart_models.dart';

class ChartToolsPreferences {
  static const labels = <String, String>{
    'showEma': 'EMA 20/50',
    'showBollinger': 'Bollinger',
    'showVolumeProfile': 'Volume Profile',
    'showTradeZones': 'مناطق الصفقة',
    'showSignals': 'إشارات AI',
    'showMyTrades': 'صفقاتي',
    'showVolumePane': 'Volume',
    'showRsiPane': 'RSI (14)',
    'showAiHeatmap': 'AI Heatmap',
  };
  final Set<String> visible;
  final Map<String, bool> enabled;
  ChartToolsPreferences({Set<String>? visible, Map<String, bool>? enabled})
    : visible = Set.unmodifiable(visible ?? labels.keys.toSet()), enabled = Map.unmodifiable(enabled ?? {});

  factory ChartToolsPreferences.fromConfig(SuperchartConfig config, Set<String> visible) => ChartToolsPreferences(visible: visible, enabled: {
    'showEma': config.showEma,
    'showBollinger': config.showBollinger,
    'showVolumeProfile': config.showVolumeProfile,
    'showTradeZones': config.showTradeZones,
    'showSignals': config.showSignals,
    'showMyTrades': config.showMyTrades,
    'showVolumePane': config.showVolumePane,
    'showRsiPane': config.showRsiPane,
    'showAiHeatmap': config.showAiHeatmap,
  });

  SuperchartConfig apply(SuperchartConfig config) => config.copyWith(
    showEma: visible.contains('showEma') && (enabled['showEma'] ?? config.showEma),
    showBollinger: visible.contains('showBollinger') && (enabled['showBollinger'] ?? config.showBollinger),
    showVolumeProfile: visible.contains('showVolumeProfile') && (enabled['showVolumeProfile'] ?? config.showVolumeProfile),
    showTradeZones: visible.contains('showTradeZones') && (enabled['showTradeZones'] ?? config.showTradeZones),
    showSignals: visible.contains('showSignals') && (enabled['showSignals'] ?? config.showSignals),
    showMyTrades: visible.contains('showMyTrades') && (enabled['showMyTrades'] ?? config.showMyTrades),
    showVolumePane: visible.contains('showVolumePane') && (enabled['showVolumePane'] ?? config.showVolumePane),
    showRsiPane: visible.contains('showRsiPane') && (enabled['showRsiPane'] ?? config.showRsiPane),
    showAiHeatmap: visible.contains('showAiHeatmap') && (enabled['showAiHeatmap'] ?? config.showAiHeatmap),
  );
}

class ChartToolsStore {
  final File? file;
  ChartToolsStore({File? file}) : file = file ?? _userFile();
  static File? _userFile() {
    if(kIsWeb)return null;
    final folder = Platform.environment['LOCALAPPDATA'];
    return folder == null || folder.isEmpty ? null : File('$folder/QuantAI/chart_tools.json');
  }
  Future<ChartToolsPreferences> load() async {
    try {
      final data = jsonDecode(kIsWeb ? (readBrowserPreference('chart_tools') ?? '{}') : await file!.readAsString()) as Map;
      final visible = data['visible'] as List;
      final enabled = data['enabled'] as Map;
      return ChartToolsPreferences(visible: visible.whereType<String>().where(ChartToolsPreferences.labels.containsKey).toSet(),
        enabled: {for (final key in ChartToolsPreferences.labels.keys) if (enabled[key] is bool) key: enabled[key] as bool});
    } catch (_) { return ChartToolsPreferences(); }
  }
  Future<void> save(ChartToolsPreferences value) async {
    if(kIsWeb){writeBrowserPreference('chart_tools',jsonEncode({'visible':value.visible.toList(),'enabled':value.enabled}));return;}
    final target = file;
    if (target == null) throw const FileSystemException('مجلد الإعدادات غير متاح');
    await target.parent.create(recursive: true);
    final temporary = File('${target.path}.$pid.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await temporary.writeAsString(jsonEncode({'visible': value.visible.toList(), 'enabled': value.enabled}), flush: true);
    await temporary.rename(target.path);
  }
}
