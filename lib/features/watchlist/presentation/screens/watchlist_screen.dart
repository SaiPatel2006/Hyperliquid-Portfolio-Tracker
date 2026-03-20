import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/price_flash_text.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../market/presentation/widgets/asset_detail_sheet.dart';
import '../../../shell/presentation/providers/shell_providers.dart';
import '../providers/watchlist_providers.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlist = ref.watch(watchlistProvider);
    final marketsAsync = ref.watch(marketTickersProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        const SectionTitle(
          title: 'Watchlist',
          subtitle: 'Starred symbols from Markets land here automatically.',
          trailing: Icon(Icons.star_rounded, color: AppColors.warning),
        ),
        const SizedBox(height: 10),
        if (watchlist.isEmpty)
          TerminalCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NO WATCHLIST YET',
                  style: TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Star assets in Markets and they will appear here automatically.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    ref.read(shellTabIndexProvider.notifier).setIndex(1);
                  },
                  child: const Text('OPEN MARKETS'),
                ),
              ],
            ),
          )
        else
          ...marketsAsync.when(
            data: (markets) {
              final starred = markets.where((market) => watchlist.contains(market.symbol)).toList();
              return starred
                  .map(
                    (market) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => showAssetDetailSheet(
                          context,
                          symbol: market.symbol,
                          market: market,
                        ),
                        child: TerminalCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 54,
                                child: Text(
                                  market.symbol,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SizedBox(
                                  height: 36,
                                  child: Sparkline(
                                    points: market.buildSparkline(),
                                    color: market.isPositive ? AppColors.profit : AppColors.loss,
                                    height: 36,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              PriceFlashText(
                                value: market.lastPrice,
                                text: _formatMarketPrice(market.lastPrice),
                                style: const TextStyle(color: AppColors.textSecondary),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                _formatMarketPercent(market.changePercent),
                                style: TextStyle(
                                  color: market.isPositive ? AppColors.profit : AppColors.loss,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList();
            },
            loading: () => [
              const TerminalCard(
                child: SizedBox(height: 72),
              ),
            ],
            error: (error, stackTrace) => [
              TerminalCard(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Unable to load watchlist markets.\n$error',
                  style: const TextStyle(color: AppColors.loss),
                ),
              ),
            ],
          ),
      ],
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
