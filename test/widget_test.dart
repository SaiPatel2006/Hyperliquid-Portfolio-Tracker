import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hyperliquid_portfolio_tracker/app/app.dart';
import 'package:hyperliquid_portfolio_tracker/features/market/domain/entities/market_ticker.dart';
import 'package:hyperliquid_portfolio_tracker/features/market/presentation/providers/market_providers.dart';

void main() {
  testWidgets('renders wallet-first landing shell', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketTickersProvider.overrideWith(
            (ref) => Stream.value(
              const [
                MarketTicker(
                  symbol: 'BTC',
                  lastPrice: 108422.10,
                  previousDayPrice: 104000,
                  volume24h: 1200000000,
                ),
                MarketTicker(
                  symbol: 'ETH',
                  lastPrice: 5821.42,
                  previousDayPrice: 5730,
                  volume24h: 740000000,
                ),
                MarketTicker(
                  symbol: 'SOL',
                  lastPrice: 246.33,
                  previousDayPrice: 251.70,
                  volume24h: 410000000,
                ),
              ],
            ),
          ),
        ],
        child: const PortfolioTrackerApp(),
      ),
    );

    expect(find.text('Hyperliquid Portfolio Terminal'), findsOneWidget);
    expect(find.text('LIVE TRACKING BOOT'), findsOneWidget);
    expect(find.text('START TRACKING'), findsOneWidget);
    expect(find.text('Markets'), findsOneWidget);
    expect(find.text('Portfolio'), findsOneWidget);
  });
}
