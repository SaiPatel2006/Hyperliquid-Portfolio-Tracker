import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../../markets/presentation/screens/markets_screen.dart';
import '../../../portfolio/presentation/screens/portfolio_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../../watchlist/presentation/screens/watchlist_screen.dart';
import '../providers/shell_providers.dart';

class TradingShellScreen extends ConsumerWidget {
  const TradingShellScreen({super.key});

  static const _screens = [
    DashboardScreen(),
    MarketsScreen(),
    PortfolioScreen(),
    WatchlistScreen(),
    SettingsScreen(),
  ];

  static const _items = [
    BottomNavigationBarItem(
      icon: Icon(Icons.home_rounded),
      label: 'Home',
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
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(shellTabIndexProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(currentIndex),
          child: _screens[currentIndex],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.bottomNavigationBarTheme.backgroundColor ?? theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.dividerColor),
            boxShadow: [
              BoxShadow(
                color: theme.brightness == Brightness.dark
                    ? Colors.black54
                    : Colors.black12,
                blurRadius: 22,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BottomNavigationBar(
              currentIndex: currentIndex,
              items: _items,
              onTap: (index) {
                ref.read(shellTabIndexProvider.notifier).setIndex(index);
              },
            ),
          ),
        ),
      ),
    );
  }
}
