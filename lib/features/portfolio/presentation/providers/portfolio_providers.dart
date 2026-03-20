import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/hyperliquid_portfolio_repository.dart';
import '../../domain/entities/portfolio_snapshot.dart';
import '../../domain/repositories/portfolio_repository.dart';

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  return HyperliquidPortfolioRepository();
});

final activeWalletAddressProvider =
    NotifierProvider<ActiveWalletAddressNotifier, String?>(ActiveWalletAddressNotifier.new);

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
  }
}
