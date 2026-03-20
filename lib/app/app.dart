import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/shell/presentation/screens/trading_shell_screen.dart';
import '../features/settings/presentation/providers/settings_providers.dart';
import 'theme.dart';

class PortfolioTrackerApp extends ConsumerWidget {
  const PortfolioTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);

    return MaterialApp(
      title: 'Hyperliquid Portfolio Tracker',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: settings.themeMode,
      home: const TradingShellScreen(),
    );
  }
}
