import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/hyperliquid_portfolio_repository.dart';
import '../../domain/entities/portfolio_snapshot.dart';
import '../../domain/repositories/portfolio_repository.dart';

const _recentWalletsKey = 'portfolio.recent_wallets';

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  return HyperliquidPortfolioRepository();
});

final activeWalletAddressProvider =
    NotifierProvider<ActiveWalletAddressNotifier, String?>(ActiveWalletAddressNotifier.new);

final recentWalletsProvider =
    NotifierProvider<RecentWalletsNotifier, List<String>>(RecentWalletsNotifier.new);

final portfolioFocusProvider =
    NotifierProvider<PortfolioFocusNotifier, PortfolioFocusTarget?>(PortfolioFocusNotifier.new);

final portfolioSnapshotProvider =
    FutureProvider.autoDispose.family<PortfolioSnapshot, String>((ref, address) {
  final repository = ref.watch(portfolioRepositoryProvider);
  return repository.getPortfolioSnapshot(address);
});

final activePortfolioSnapshotProvider = FutureProvider<PortfolioSnapshot?>((ref) async {
  final address = ref.watch(activeWalletAddressProvider);
  if (address == null) return null;
  return ref.watch(portfolioSnapshotProvider(address).future);
});

class ActiveWalletAddressNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setAddress(String? address) {
    state = address;
    if (address != null) {
      ref.read(recentWalletsProvider.notifier).record(address);
    }
  }
}

class RecentWalletsNotifier extends Notifier<List<String>> {
  bool _loaded = false;

  @override
  List<String> build() {
    if (!_loaded) {
      _loaded = true;
      _restore();
    }
    return const <String>[];
  }

  void record(String address) {
    final next = <String>[
      address,
      ...state.where((item) => item != address),
    ].take(5).toList(growable: false);
    state = next;
    _persist();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getStringList(_recentWalletsKey) ?? const <String>[];
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentWalletsKey, state);
  }
}

enum PortfolioFocusTarget {
  summary,
  positions,
  risk,
}

class PortfolioFocusNotifier extends Notifier<PortfolioFocusTarget?> {
  @override
  PortfolioFocusTarget? build() => null;

  void focus(PortfolioFocusTarget target) {
    state = target;
  }

  void clear() {
    state = null;
  }
}
