import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'browser_preferences_stub.dart'
    if (dart.library.js_interop) 'browser_preferences_web.dart';

class DashboardTabs {
  static const labels = [
    'الشارت وتحليل العملة',
    'الماسح المباشر',
    'المحفظة',
    'سجل الإشارات',
    'الاختبار الرجعي',
    'حالة التدريب',
    'تجربة 15 دقيقة • 25 USDT',
    'الحساب الأساسي • قراءة فقط',
    'تجربة 5 دقائق • 25 USDT',
    'فرص الفريمات • قرار الدخول والخروج',
  ];
  static const defaults = [9, 0, 6, 8, 1, 2, 3, 4, 5, 7];
  static List<int> normalize(dynamic input) {
    final result = <int>[];
    if (input is List) {
      for (final id in input) {
        if (id is int && id >= 0 && id < labels.length && !result.contains(id)) {
          result.add(id);
        }
      }
    }
    for (final id in defaults) {
      if (!result.contains(id)) result.add(id);
    }
    return result;
  }
}

class DashboardTabsStore {
  final File? file;
  DashboardTabsStore({File? file})
    : file =
          file ??
          (kIsWeb || Platform.environment['LOCALAPPDATA'] == null
              ? null
              : File(
                  '${Platform.environment['LOCALAPPDATA']}/QuantAI/dashboard_tabs.json',
                ));
  Future<List<int>> load() async {
    try {
      return DashboardTabs.normalize(
        jsonDecode(
          kIsWeb
              ? readBrowserPreference('dashboard_tabs') ?? 'null'
              : await file!.readAsString(),
        ),
      );
    } catch (_) {
      return List.of(DashboardTabs.defaults);
    }
  }

  Future<void> save(List<int> order) async {
    final value = jsonEncode(DashboardTabs.normalize(order));
    if (kIsWeb) {
      writeBrowserPreference('dashboard_tabs', value);
      return;
    }
    if (file == null) {
      throw const FileSystemException('مجلد إعدادات التبويبات غير متاح');
    }
    await file!.parent.create(recursive: true);
    final temporary = File('${file!.path}.tmp');
    await temporary.writeAsString(value, flush: true);
    await temporary.rename(file!.path);
  }
}
