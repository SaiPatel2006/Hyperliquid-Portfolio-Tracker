import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../../markets/presentation/screens/markets_screen.dart';
import '../../../portfolio/presentation/screens/portfolio_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../../watchlist/presentation/screens/watchlist_screen.dart';

class TradingShellScreen extends StatefulWidget {
  const TradingShellScreen({super.key});

  @override
  State<TradingShellScreen> createState() => _TradingShellScreenState();
}

class _TradingShellScreenState extends State<TradingShellScreen> {
  int _currentIndex = 0;

  static const _screens = [
    DashboardScreen(),
    MarketsScreen(),
    PortfolioScreen(),
    WatchlistScreen(),
    SettingsScreen(),
  ];

  static const _items = [
    BottomNavigationBarItem(
      icon: Icon(Icons.dashboard_rounded),
      label: 'Dashboard',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.candlestick_chart_rounded),
      label: 'Markets',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.account_balance_wallet_rounded),
      label: 'Portfolio',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.star_rounded),
      label: 'Watchlist',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.tune_rounded),
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 22,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              items: _items,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
            ),
          ),
        ),
      ),
    );
  }
}
