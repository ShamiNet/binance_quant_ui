import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'services/api_credentials.dart';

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
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E131D),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFF0B90B),
          secondary: Color(0xFF00C853),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}
