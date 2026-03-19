import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../market/domain/entities/market_ticker.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../market/presentation/widgets/asset_detail_sheet.dart';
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
  MarketSortOption _sortOption = MarketSortOption.volume;

  @override
  Widget build(BuildContext context) {
    final marketsAsync = ref.watch(marketTickersProvider);
    final watchlist = ref.watch(watchlistProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        const SectionTitle(
          title: 'Markets',
          subtitle: 'Tap assets for detail, sort the tape, and star symbols into watchlist.',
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
        const SizedBox(height: 12),
        ...marketsAsync.when(
          data: (markets) => _sortMarkets(markets, _sortOption)
              .take(20)
              .map(
                (market) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MarketRow(
                    market: market,
                    isStarred: watchlist.contains(market.symbol),
                    onStarTap: () => ref.read(watchlistProvider.notifier).toggle(market.symbol),
                  ),
                ),
              )
              .toList(),
          loading: () => List.generate(
            6,
            (index) => const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: TerminalCard(
                child: SizedBox(height: 72),
              ),
            ),
          ),
          error: (error, stackTrace) => [
            TerminalCard(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Unable to load markets.\n$error',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MarketRow extends StatelessWidget {
  const _MarketRow({
    required this.market,
    required this.isStarred,
    required this.onStarTap,
  });

  final MarketTicker market;
  final bool isStarred;
  final VoidCallback onStarTap;

  @override
  Widget build(BuildContext context) {
    final changeColor = market.isPositive ? AppColors.profit : AppColors.loss;

    return InkWell(
      onTap: () => showAssetDetailSheet(
        context,
        symbol: market.symbol,
        market: market,
      ),
      child: TerminalCard(
        padding: const EdgeInsets.all(12),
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
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatMarketPrice(market.lastPrice),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 90,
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
