import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/hyperliquid_market_repository.dart';
import '../../domain/entities/market_ticker.dart';
import '../../domain/repositories/market_repository.dart';

final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  return HyperliquidMarketRepository();
});

final marketTickersProvider = StreamProvider.autoDispose<List<MarketTicker>>((ref) {
  final repository = ref.watch(marketRepositoryProvider);
  return repository.watchMarketTickers();
});
