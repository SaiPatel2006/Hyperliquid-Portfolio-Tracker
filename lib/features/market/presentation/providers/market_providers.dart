import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../data/repositories/hyperliquid_market_repository.dart';
import '../../domain/entities/market_ticker.dart';
import '../../domain/repositories/market_repository.dart';

class MarketBreadth {
  const MarketBreadth({
    required this.advancers,
    required this.decliners,
    required this.flat,
    required this.averageChange,
  });

  final int advancers;
  final int decliners;
  final int flat;
  final double averageChange;
}

class MarketAlert {
  const MarketAlert({
    required this.message,
    required this.color,
  });

  final String message;
  final Color color;
}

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

final marketBreadthProvider = Provider<MarketBreadth>((ref) {
  final tickers = ref.watch(marketTickersProvider).maybeWhen(
        data: (data) => data,
        orElse: () => const <MarketTicker>[],
      );

  if (tickers.isEmpty) {
    return const MarketBreadth(
      advancers: 0,
      decliners: 0,
      flat: 0,
      averageChange: 0,
    );
  }

  final advancers = tickers.where((ticker) => ticker.changePercent > 0).length;
  final decliners = tickers.where((ticker) => ticker.changePercent < 0).length;
  final flat = tickers.length - advancers - decliners;
  final averageChange =
      tickers.fold<double>(0, (sum, ticker) => sum + ticker.changePercent) / tickers.length;

  return MarketBreadth(
    advancers: advancers,
    decliners: decliners,
    flat: flat,
    averageChange: averageChange,
  );
});

final heatmapTickersProvider = Provider<List<MarketTicker>>((ref) {
  final tickers = ref.watch(marketTickersProvider).maybeWhen(
        data: (data) => data,
        orElse: () => const <MarketTicker>[],
      );
  final sorted = [...tickers]..sort((a, b) => b.volume24h.compareTo(a.volume24h));
  return sorted.take(10).toList(growable: false);
});

final marketAlertsProvider = Provider<List<MarketAlert>>((ref) {
  final topGainers = ref.watch(topGainersProvider);
  final topLosers = ref.watch(topLosersProvider);
  final highestVolume = ref.watch(highestVolumeProvider);
  final alerts = <MarketAlert>[];

  if (topLosers.isNotEmpty && topLosers.first.changePercent <= -2) {
    alerts.add(
      MarketAlert(
        message:
            '${topLosers.first.symbol} down ${topLosers.first.changePercent.abs().toStringAsFixed(2)}% on the day.',
        color: AppColors.loss,
      ),
    );
  }

  if (topGainers.isNotEmpty && topGainers.first.changePercent >= 2) {
    alerts.add(
      MarketAlert(
        message: '${topGainers.first.symbol} leading with ${topGainers.first.changePercent.toStringAsFixed(2)}%.',
        color: AppColors.profit,
      ),
    );
  }

  final elevatedFunding = highestVolume
      .where((ticker) => (ticker.fundingRate?.abs() ?? 0) >= 0.01)
      .toList(growable: false);
  if (elevatedFunding.isNotEmpty) {
    alerts.add(
      MarketAlert(
        message:
            '${elevatedFunding.first.symbol} funding elevated at ${elevatedFunding.first.fundingRate!.toStringAsFixed(4)}%.',
        color: AppColors.warning,
      ),
    );
  }

  if (alerts.isEmpty && highestVolume.isNotEmpty) {
    alerts.add(
      MarketAlert(
        message:
            '${highestVolume.first.symbol} is dominating volume at ${_formatCompactVolume(highestVolume.first.volume24h)}.',
        color: AppColors.primary,
      ),
    );
  }

  return alerts.take(3).toList(growable: false);
});

String _formatCompactVolume(double value) {
  if (value.abs() >= 1000000000) {
    return '${(value / 1000000000).toStringAsFixed(2)}B';
  }
  if (value.abs() >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(2)}M';
  }
  if (value.abs() >= 1000) {
    return '${(value / 1000).toStringAsFixed(2)}K';
  }
  return value.toStringAsFixed(0);
}
