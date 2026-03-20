import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/hyperliquid_market_repository.dart';
import '../../domain/entities/market_ticker.dart';
import '../../domain/repositories/market_repository.dart';

final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  return HyperliquidMarketRepository();
});

final marketTickersProvider = StreamProvider<List<MarketTicker>>((ref) {
  final repository = ref.watch(marketRepositoryProvider);
  return repository.watchMarketTickers();
});

final marketTickerMapProvider = Provider<Map<String, MarketTicker>>((ref) {
  return ref.watch(marketTickersProvider).maybeWhen(
        data: (tickers) => {
          for (final ticker in tickers) ticker.symbol: ticker,
        },
        orElse: () => const <String, MarketTicker>{},
      );
});

final topMarketTickersProvider = Provider<List<MarketTicker>>((ref) {
  const symbols = ['BTC', 'ETH', 'SOL'];
  final marketMap = ref.watch(marketTickerMapProvider);

  return symbols
      .map((symbol) => marketMap[symbol])
      .whereType<MarketTicker>()
      .toList(growable: false);
});

final topGainersProvider = Provider<List<MarketTicker>>((ref) {
  final tickers = [
    ...ref.watch(marketTickersProvider).maybeWhen(
          data: (data) => data,
          orElse: () => const <MarketTicker>[],
        ),
  ];
  tickers.sort((a, b) => b.changePercent.compareTo(a.changePercent));
  return tickers.take(5).toList(growable: false);
});

final topLosersProvider = Provider<List<MarketTicker>>((ref) {
  final tickers = [
    ...ref.watch(marketTickersProvider).maybeWhen(
          data: (data) => data,
          orElse: () => const <MarketTicker>[],
        ),
  ];
  tickers.sort((a, b) => a.changePercent.compareTo(b.changePercent));
  return tickers.take(5).toList(growable: false);
});

final highestVolumeProvider = Provider<List<MarketTicker>>((ref) {
  final tickers = [
    ...ref.watch(marketTickersProvider).maybeWhen(
          data: (data) => data,
          orElse: () => const <MarketTicker>[],
        ),
  ];
  tickers.sort((a, b) => b.volume24h.compareTo(a.volume24h));
  return tickers.take(5).toList(growable: false);
});

final marketConnectionStatusProvider = Provider<String>((ref) {
  final tickers = ref.watch(marketTickersProvider);
  return tickers.when(
    data: (_) => 'connected',
    loading: () => 'syncing',
    error: (_, stackTrace) => 'disconnected',
  );
});
