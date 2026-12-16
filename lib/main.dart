import 'package:flutter/foundation.dart' show kIsWeb;
import 'widgets/web_connection_gate.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'quant_theme.dart';
import 'screens/dashboard_screen.dart';
import 'services/api_credentials.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiCredentials.initialize();
  await ApiCredentials.initializeAccountToken();
  runApp(const BinanceQuantApp());
}

class _QuantScrollBehavior extends MaterialScrollBehavior {
  const _QuantScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class BinanceQuantApp extends StatelessWidget {
  const BinanceQuantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ارتقاء | منصة التحليل الكمي والذكاء الاصطناعي',
      debugShowCheckedModeBanner: false,
      theme: QuantTheme.dark,
      scrollBehavior: const _QuantScrollBehavior(),
      home: kIsWeb ? const WebConnectionGate() : const DashboardScreen(),
    );
  }
}
