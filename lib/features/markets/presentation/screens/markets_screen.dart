import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/connection_badge.dart';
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
    final breadth = ref.watch(marketBreadthProvider);
    final connectionStatus = ref.watch(marketConnectionStatusProvider);
    final alerts = ref.watch(marketAlertsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        SectionTitle(
          title: 'Markets',
          subtitle: 'Search, sort, and star symbols into your watchlist.',
          trailing: ConnectionBadge(status: connectionStatus),
        ),
        const SizedBox(height: 6),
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
                _AlertsPanel(alerts: alerts),
                const SizedBox(height: 12),
                _MarketPulseBoard(
                  topGainers: topGainers,
                  topLosers: topLosers,
                  highestVolume: highestVolume,
                  breadth: breadth,
                ),
                const SizedBox(height: 12),
                _SectionBlock(
                  title: _query.isEmpty ? 'All Markets' : 'Search Results',
                  subtitle: _query.isEmpty
                      ? 'Full available market list.'
                      : 'Filtered results for "$_query".',
                  child: filtered.isEmpty
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'No assets match that search.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                });
                              },
                              child: const Text('CLEAR SEARCH'),
                            ),
                          ],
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

class _AlertsPanel extends StatelessWidget {
  const _AlertsPanel({
    required this.alerts,
  });

  final List<MarketAlert> alerts;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MARKET ALERTS',
            style: TextStyle(
              color: AppColors.warning,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          ...alerts.map(
            (alert) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: alert.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      alert.message,
                      style: const TextStyle(color: AppColors.textSecondary),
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

class _MarketPulseBoard extends StatelessWidget {
  const _MarketPulseBoard({
    required this.topGainers,
    required this.topLosers,
    required this.highestVolume,
    required this.breadth,
  });

  final List<MarketTicker> topGainers;
  final List<MarketTicker> topLosers;
  final List<MarketTicker> highestVolume;
  final MarketBreadth breadth;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MARKET PULSE',
            style: TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _PulseStat(
                label: 'Advancers',
                value: '${breadth.advancers}',
                color: AppColors.profit,
              ),
              _PulseStat(
                label: 'Decliners',
                value: '${breadth.decliners}',
                color: AppColors.loss,
              ),
              _PulseStat(
                label: 'Flat',
                value: '${breadth.flat}',
                color: AppColors.textSecondary,
              ),
              _PulseStat(
                label: 'Avg Change',
                value: _formatMarketPercent(breadth.averageChange),
                color: breadth.averageChange >= 0 ? AppColors.profit : AppColors.loss,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MoverColumn(
                  title: 'Leaders',
                  accent: AppColors.profit,
                  tickers: topGainers,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MoverColumn(
                  title: 'Laggers',
                  accent: AppColors.loss,
                  tickers: topLosers,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MoverColumn(
                  title: 'Volume',
                  accent: AppColors.primary,
                  tickers: highestVolume,
                  useVolume: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoverColumn extends StatelessWidget {
  const _MoverColumn({
    required this.title,
    required this.accent,
    required this.tickers,
    this.useVolume = false,
  });

  final String title;
  final Color accent;
  final List<MarketTicker> tickers;
  final bool useVolume;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          if (tickers.isEmpty)
            const Text(
              'Waiting...',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            )
          else
            ...tickers.take(4).map(
              (ticker) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticker.symbol,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      useVolume
                          ? _formatCompactNumber(ticker.volume24h)
                          : _formatMarketPercent(ticker.changePercent),
                      style: TextStyle(
                        color: useVolume
                            ? AppColors.primary
                            : ticker.isPositive
                                ? AppColors.profit
                                : AppColors.loss,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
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

class _PulseStat extends StatelessWidget {
  const _PulseStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 90),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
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

String _formatCompactNumber(double value) {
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
