import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/price_flash_text.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../market/domain/entities/market_ticker.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../market/presentation/widgets/asset_detail_sheet.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../watchlist/presentation/providers/watchlist_providers.dart';

enum MarketSortOption {
  volume,
  change,
  openInterest,
  funding,
}

class MarketsScreen extends ConsumerStatefulWidget {
  const MarketsScreen({super.key});

  @override
  ConsumerState<MarketsScreen> createState() => _MarketsScreenState();
}

class _MarketsScreenState extends ConsumerState<MarketsScreen> {
  final TextEditingController _searchController = TextEditingController();
  MarketSortOption _sortOption = MarketSortOption.volume;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final marketsAsync = ref.watch(marketTickersProvider);
    final watchlist = ref.watch(watchlistProvider);
    final settings = ref.watch(appSettingsProvider);
    final topGainers = ref.watch(topGainersProvider);
    final topLosers = ref.watch(topLosersProvider);
    final highestVolume = ref.watch(highestVolumeProvider);
    final connectionStatus = ref.watch(marketConnectionStatusProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        const SectionTitle(
          title: 'Markets',
          subtitle: 'Search, sort, and star symbols into your watchlist.',
        ),
        const SizedBox(height: 6),
        TerminalCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Text(
                'FEED',
                style: TextStyle(
                  color: AppColors.textMuted,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                connectionStatus.toUpperCase(),
                style: TextStyle(
                  color: switch (connectionStatus) {
                    'connected' => AppColors.profit,
                    'syncing' => AppColors.warning,
                    _ => AppColors.loss,
                  },
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TerminalCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search BTC, ETH, SOL...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: (value) {
                  setState(() {
                    _query = value.trim().toUpperCase();
                  });
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SortChip(
                    label: 'Volume',
                    selected: _sortOption == MarketSortOption.volume,
                    onTap: () => setState(() => _sortOption = MarketSortOption.volume),
                  ),
                  _SortChip(
                    label: '24h Change',
                    selected: _sortOption == MarketSortOption.change,
                    onTap: () => setState(() => _sortOption = MarketSortOption.change),
                  ),
                  _SortChip(
                    label: 'Open Interest',
                    selected: _sortOption == MarketSortOption.openInterest,
                    onTap: () => setState(() => _sortOption = MarketSortOption.openInterest),
                  ),
                  _SortChip(
                    label: 'Funding',
                    selected: _sortOption == MarketSortOption.funding,
                    onTap: () => setState(() => _sortOption = MarketSortOption.funding),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _MoversPanel(
          title: 'Top Gainers',
          tickers: topGainers,
          accent: AppColors.profit,
        ),
        const SizedBox(height: 12),
        _MoversPanel(
          title: 'Top Losers',
          tickers: topLosers,
          accent: AppColors.loss,
        ),
        const SizedBox(height: 12),
        _MoversPanel(
          title: 'Highest Volume',
          tickers: highestVolume,
          accent: AppColors.primary,
        ),
        const SizedBox(height: 12),
        marketsAsync.when(
          data: (markets) {
            final sorted = _sortMarkets(markets, _sortOption);
            final topFive = sorted.take(5).toList();
            final filtered = _query.isEmpty
                ? sorted
                : sorted.where((market) => market.symbol.contains(_query)).toList();

            return Column(
              children: [
                _SectionBlock(
                  title: 'Top 5 Popular',
                  subtitle: 'Highest-priority names under the current sort.',
                  child: Column(
                    children: topFive
                        .map(
                          (market) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _MarketRow(
                              market: market,
                              isStarred: watchlist.contains(market.symbol),
                              onStarTap: () =>
                                  ref.read(watchlistProvider.notifier).toggle(market.symbol),
                              compact: settings.compactMarkets,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                _SectionBlock(
                  title: _query.isEmpty ? 'All Markets' : 'Search Results',
                  subtitle: _query.isEmpty
                      ? 'Full available market list.'
                      : 'Filtered results for "$_query".',
                  child: filtered.isEmpty
                      ? const Text(
                          'No assets match that search.',
                          style: TextStyle(color: AppColors.textSecondary),
                        )
                      : Column(
                          children: filtered
                              .map(
                                (market) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _MarketRow(
                                    market: market,
                                    isStarred: watchlist.contains(market.symbol),
                                    onStarTap: () => ref
                                        .read(watchlistProvider.notifier)
                                        .toggle(market.symbol),
                                    compact: settings.compactMarkets,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
              ],
            );
          },
          loading: () => Column(
            children: List.generate(
              6,
              (index) => const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: TerminalCard(
                  child: SizedBox(height: 72),
                ),
              ),
            ),
          ),
          error: (error, stackTrace) => TerminalCard(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Unable to load markets.\n$error',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _MarketRow extends StatelessWidget {
  const _MarketRow({
    required this.market,
    required this.isStarred,
    required this.onStarTap,
    required this.compact,
  });

  final MarketTicker market;
  final bool isStarred;
  final VoidCallback onStarTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final changeColor = market.isPositive ? AppColors.profit : AppColors.loss;
    final rowPadding = compact ? 8.0 : 16.0;
    final symbolFontSize = compact ? 16.0 : 19.0;
    final priceStyle = compact ? 12.0 : 14.0;
    final sparklineWidth = compact ? 72.0 : 104.0;

    return InkWell(
      onTap: () => showAssetDetailSheet(
        context,
        symbol: market.symbol,
        market: market,
      ),
      child: TerminalCard(
        padding: EdgeInsets.all(rowPadding),
        child: Row(
          children: [
            IconButton(
              onPressed: onStarTap,
              icon: Icon(
                isStarred ? Icons.star_rounded : Icons.star_border_rounded,
                color: isStarred ? AppColors.warning : AppColors.textMuted,
              ),
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    market.symbol,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: symbolFontSize,
                    ),
                  ),
                  const SizedBox(height: 4),
                  PriceFlashText(
                    value: market.lastPrice,
                    text: _formatMarketPrice(market.lastPrice),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: priceStyle,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: sparklineWidth,
              child: Sparkline(
                points: market.buildSparkline(),
                color: changeColor,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 72,
              child: Text(
                _formatMarketPercent(market.changePercent),
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: changeColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoversPanel extends StatelessWidget {
  const _MoversPanel({
    required this.title,
    required this.tickers,
    required this.accent,
  });

  final String title;
  final List<MarketTicker> tickers;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          if (tickers.isEmpty)
            const Text(
              'Waiting for market data...',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ...tickers.map(
              (ticker) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        ticker.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(
                      child: PriceFlashText(
                        value: ticker.lastPrice,
                        text: _formatMarketPrice(ticker.lastPrice),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Text(
                      _formatMarketPercent(ticker.changePercent),
                      style: TextStyle(
                        color: ticker.isPositive ? AppColors.profit : AppColors.loss,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.18) : AppColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

List<MarketTicker> _sortMarkets(List<MarketTicker> markets, MarketSortOption sortOption) {
  final sorted = [...markets];

  switch (sortOption) {
    case MarketSortOption.volume:
      sorted.sort((a, b) => b.volume24h.compareTo(a.volume24h));
      break;
    case MarketSortOption.change:
      sorted.sort((a, b) => b.changePercent.compareTo(a.changePercent));
      break;
    case MarketSortOption.openInterest:
      sorted.sort((a, b) => (b.openInterest ?? 0).compareTo(a.openInterest ?? 0));
      break;
    case MarketSortOption.funding:
      sorted.sort((a, b) => (b.fundingRate ?? 0).compareTo(a.fundingRate ?? 0));
      break;
  }

  return sorted;
}

String _formatMarketPrice(double value) {
  final decimals = value >= 1000 ? 2 : value >= 1 ? 3 : 4;
  final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: decimals);
  return formatter.format(value);
}

String _formatMarketPercent(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}
