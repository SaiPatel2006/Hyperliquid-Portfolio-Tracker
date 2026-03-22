import '../entities/market_ticker.dart';

abstract class MarketRepository {
  Stream<List<MarketTicker>> watchMarketTickers();
}
