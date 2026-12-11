import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'services/api_credentials.dart';
import 'quant_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiCredentials.initialize();
  runApp(const BinanceQuantApp());
}

class BinanceQuantApp extends StatelessWidget {
  const BinanceQuantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Binance Spot Quant & AI',
      debugShowCheckedModeBanner: false,
      theme: QuantTheme.dark,
      home: const DashboardScreen(),
    );
  }
}
