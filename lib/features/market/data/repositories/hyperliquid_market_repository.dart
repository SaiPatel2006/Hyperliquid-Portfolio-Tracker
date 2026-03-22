import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../../core/network/hyperliquid_api.dart';
import '../../domain/entities/market_ticker.dart';
import '../../domain/repositories/market_repository.dart';

class HyperliquidMarketRepository implements MarketRepository {
  HyperliquidMarketRepository({
    Dio? dio,
  }) : _dio = dio ?? Dio();

  final Dio _dio;

  @override
  Stream<List<MarketTicker>> watchMarketTickers() async* {
    var tickers = await _fetchInitialTickers();
    yield tickers;

    final channel = WebSocketChannel.connect(Uri.parse(HyperliquidApi.websocketUrl));

    try {
      channel.sink.add(
        jsonEncode({
          'method': 'subscribe',
          'subscription': {'type': 'allMids'},
        }),
      );

      await for (final event in channel.stream) {
        final payload = jsonDecode(event as String);

        if (payload is! Map<String, dynamic>) continue;
        if (payload['channel'] != 'allMids') continue;

        final data = payload['data'];
        if (data is! Map<String, dynamic>) continue;

        final mids = data['mids'];
        if (mids is! Map) continue;
        final now = DateTime.now();

        tickers = tickers
            .map((ticker) {
              final nextMid = _toDouble(mids[ticker.symbol]);
              if (nextMid == null) return ticker;

              final nextTicks = nextMid == ticker.lastPrice
                  ? ticker.recentTicks
                  : [
                      ...ticker.recentTicks,
                      MarketTick(
                        price: nextMid,
                        timestamp: now,
                      ),
                    ].takeLast(24);

              return ticker.copyWith(
                lastPrice: nextMid,
                markPrice: nextMid,
                recentTicks: nextTicks,
              );
            })
            .toList()
          ..sort((a, b) => b.volume24h.compareTo(a.volume24h));

        yield tickers;
      }
    } finally {
      await channel.sink.close();
    }
  }

  Future<List<MarketTicker>> _fetchInitialTickers() async {
    final response = await _dio.post<dynamic>(
      HyperliquidApi.infoUrl,
      data: {'type': 'metaAndAssetCtxs'},
      options: Options(
        headers: {'Content-Type': 'application/json'},
      ),
    );

    final data = response.data;
    if (data is! List || data.length < 2) {
      throw const FormatException('Unexpected metaAndAssetCtxs response shape');
    }

    final meta = data[0];
    final contexts = data[1];

    if (meta is! Map<String, dynamic>) {
      throw const FormatException('Missing meta payload');
    }
    if (contexts is! List) {
      throw const FormatException('Missing asset contexts payload');
    }

    final universe = meta['universe'];
    if (universe is! List) {
      throw const FormatException('Missing universe in meta payload');
    }

    final tickers = <MarketTicker>[];

    for (var index = 0; index < universe.length && index < contexts.length; index++) {
      final rawAsset = universe[index];
      final rawContext = contexts[index];

      if (rawAsset is! Map) continue;
      if (rawContext is! Map) continue;

      final symbol = rawAsset['name']?.toString();
      if (symbol == null || symbol.isEmpty) continue;

      final markPrice = _toDouble(rawContext['markPx']) ?? 0;
      final previousDayPrice = _toDouble(rawContext['prevDayPx']) ?? markPrice;
      final volume24h = _toDouble(rawContext['dayNtlVlm']) ?? 0;
      final fundingRate = _toDouble(rawContext['funding']);
      final openInterest = _toDouble(rawContext['openInterest']);
      final midPrice = _toDouble(rawContext['midPx']) ?? markPrice;

      tickers.add(
        MarketTicker(
          symbol: symbol,
          lastPrice: midPrice,
          previousDayPrice: previousDayPrice,
          volume24h: volume24h,
          recentTicks: [
            MarketTick(
              price: midPrice,
              timestamp: DateTime.now(),
            ),
          ],
          markPrice: markPrice,
          fundingRate: fundingRate,
          openInterest: openInterest,
        ),
      );
    }

    tickers.sort((a, b) => b.volume24h.compareTo(a.volume24h));
    return tickers;
  }

  double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

extension on List<MarketTick> {
  List<MarketTick> takeLast(int count) {
    if (length <= count) return this;
    return sublist(length - count);
  }
}
