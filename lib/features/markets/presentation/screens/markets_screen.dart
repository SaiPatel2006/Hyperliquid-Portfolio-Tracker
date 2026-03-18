import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../market/domain/entities/market_ticker.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';

class MarketsScreen extends ConsumerWidget {
  const MarketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marketsAsync = ref.watch(marketTickersProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        const SectionTitle(
          title: 'Markets',
          subtitle: 'Sortable majors and alts with fast scanning density.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: const [
            _SortChip(label: 'Volume', selected: true),
            _SortChip(label: '24h Change'),
            _SortChip(label: 'Open Interest'),
            _SortChip(label: 'Funding'),
          ],
        ),
        const SizedBox(height: 16),
        ...marketsAsync.when(
          data: (markets) => markets
              .take(20)
              .map(
                (market) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MarketRow(market: market),
                ),
              )
              .toList(),
          loading: () => List.generate(
            6,
            (index) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: TerminalCard(
                child: SizedBox(height: 72),
              ),
            ),
          ),
          error: (error, stackTrace) => [
            TerminalCard(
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
  });

  final MarketTicker market;

  @override
  Widget build(BuildContext context) {
    final changeColor = market.isPositive ? AppColors.profit : AppColors.loss;

    return TerminalCard(
      child: Row(
        children: [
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
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    this.selected = false,
  });

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary.withValues(alpha: 0.18) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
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
    );
  }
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
