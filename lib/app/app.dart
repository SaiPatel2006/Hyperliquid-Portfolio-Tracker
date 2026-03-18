import 'package:flutter/material.dart';

import '../features/shell/presentation/screens/trading_shell_screen.dart';
import 'theme.dart';

class PortfolioTrackerApp extends StatelessWidget {
  const PortfolioTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hyperliquid Portfolio Tracker',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const TradingShellScreen(),
    );
  }
}
