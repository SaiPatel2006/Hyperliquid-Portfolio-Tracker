import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/price_flash_text.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../presentation/providers/market_providers.dart';
import '../../../portfolio/domain/entities/portfolio_position.dart';
import '../../domain/entities/market_ticker.dart';

Future<void> showAssetDetailSheet(
  BuildContext context, {
  required String symbol,
  MarketTicker? market,
  PortfolioPosition? position,
}) {
  final theme = Theme.of(context);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
    ),
    builder: (context) => AssetDetailSheet(
      symbol: symbol,
      market: market,
      position: position,
    ),
  );
}

class AssetDetailSheet extends ConsumerStatefulWidget {
  const AssetDetailSheet({
    super.key,
    required this.symbol,
    this.market,
    this.position,
  });

  final String symbol;
  final MarketTicker? market;
  final PortfolioPosition? position;

  @override
  ConsumerState<AssetDetailSheet> createState() => _AssetDetailSheetState();
}

class _AssetDetailSheetState extends ConsumerState<AssetDetailSheet> {
  bool _showLiveTape = false;

  @override
  Widget build(BuildContext context) {
    final liveMarket = ref.watch(marketTickerMapProvider)[widget.symbol] ?? widget.market;
    final position = widget.position;
    final symbol = widget.symbol;
    final markPrice = liveMarket?.lastPrice ?? position?.markPrice ?? 0;
    final isPositive = liveMarket?.isPositive ?? position?.isProfit ?? true;
    final changeColor = isPositive ? AppColors.profit : AppColors.loss;
    final metrics = <Widget>[
      if (position != null)
        _DetailMetric(
          label: 'SIZE',
          value: position.size.toStringAsFixed(4),
          color: AppColors.textPrimary,
        ),
      if (position != null)
        _DetailMetric(
          label: 'ENTRY',
          value: _formatCompactCurrency(position.entryPrice),
          color: AppColors.textPrimary,
        ),
      if (position != null)
        _DetailMetric(
          label: 'MARK VS ENTRY',
          value: _formatMarketPercent(
            _markVsEntryPercent(markPrice, position.entryPrice),
          ),
          color: markPrice >= position.entryPrice ? AppColors.profit : AppColors.loss,
        ),
      if (liveMarket != null)
        _DetailMetric(
          label: 'VOLUME 24H',
          value: _formatAbbrev(liveMarket.volume24h),
          color: AppColors.primary,
        ),
      if (liveMarket?.openInterest != null)
        _DetailMetric(
          label: 'OPEN INT',
          value: _formatAbbrev(liveMarket!.openInterest!),
          color: AppColors.accent,
        ),
      if (liveMarket?.fundingRate != null)
        _DetailMetric(
          label: 'FUNDING',
          value: '${liveMarket!.fundingRate!.toStringAsFixed(4)}%',
          color: AppColors.warning,
        ),
      if (position?.liquidationPrice != null)
        _DetailMetric(
          label: 'LIQ PX',
          value: _formatCompactCurrency(position!.liquidationPrice!),
          color: AppColors.loss,
        ),
      if (position?.liquidationPrice != null)
        _DetailMetric(
          label: 'LIQ DIST',
          value: '${position!.liquidationDistancePercent.toStringAsFixed(1)}%',
          color: position.liquidationDistancePercent <= 10
              ? AppColors.loss
              : position.liquidationDistancePercent <= 20
                  ? AppColors.warning
                  : AppColors.profit,
        ),
      if (position != null)
        _DetailMetric(
          label: 'MARGIN USED',
          value: _formatCurrency(position.marginUsed),
          color: AppColors.warning,
        ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '$symbol :: DETAIL',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                if (position != null)
                  Text(
                    _formatSignedCurrency(position.unrealizedPnl),
                    style: TextStyle(
                      color: position.isProfit ? AppColors.profit : AppColors.loss,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TerminalCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (liveMarket?.fundingRate != null)
                        _TrendBadge(
                          label: 'FUNDING',
                          value: '${liveMarket!.fundingRate!.toStringAsFixed(4)}%',
                          color: liveMarket.fundingRate! >= 0
                              ? AppColors.warning
                              : AppColors.loss,
                        ),
                      if (liveMarket?.openInterest != null)
                        _TrendBadge(
                          label: 'OI',
                          value: _formatAbbrev(liveMarket!.openInterest!),
                          color: AppColors.accent,
                        ),
                      _TrendBadge(
                        label: 'FEED',
                        value: 'LIVE',
                        color: AppColors.profit,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailMetric(
                          label: 'MARK',
                          valueWidget: PriceFlashText(
                            value: markPrice,
                            text: _formatCompactCurrency(markPrice),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: _DetailMetric(
                          label: '24H',
                          value: liveMarket == null
                              ? _formatSignedCurrency(position?.unrealizedPnl ?? 0)
                              : _formatMarketPercent(liveMarket.changePercent),
                          color: changeColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 96,
                    width: double.infinity,
                    child: Sparkline(
                      points: liveMarket?.buildSparkline() ??
                          const [1, 1.1, 1.2, 1.1, 1.3, 1.5, 1.4],
                      color: changeColor,
                      height: 96,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _showLiveTape = !_showLiveTape;
                        });
                      },
                      icon: Icon(
                        _showLiveTape ? Icons.visibility_off_outlined : Icons.graphic_eq_rounded,
                        size: 16,
                      ),
                      label: Text(_showLiveTape ? 'HIDE LIVE TAPE' : 'SHOW LIVE TAPE'),
                    ),
                  ),
                  if (_showLiveTape) ...[
                    const SizedBox(height: 12),
                    _LiveTickTape(
                      symbol: symbol,
                      market: liveMarket,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    children: metrics
                        .map(
                          (metric) => SizedBox(
                            width: 140,
                            child: metric,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveTickTape extends StatelessWidget {
  const _LiveTickTape({
    required this.symbol,
    required this.market,
  });

  final String symbol;
  final MarketTicker? market;

  @override
  Widget build(BuildContext context) {
    final ticks = market?.recentTicks.reversed.toList() ?? const <MarketTick>[];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LIVE TAPE',
            style: TextStyle(
              color: AppColors.warning,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          if (ticks.isEmpty)
            const Text(
              'Waiting for live ticks...',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ...ticks.take(8).map(
              (tick) {
                final previousIndex = ticks.indexOf(tick) + 1;
                final previous = previousIndex < ticks.length ? ticks[previousIndex].price : tick.price;
                final directionColor = tick.price >= previous ? AppColors.profit : AppColors.loss;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 74,
                        child: Text(
                          DateFormat('HH:mm:ss').format(tick.timestamp),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          symbol,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _formatCompactCurrency(tick.price),
                          style: TextStyle(
                            color: directionColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        tick.price >= previous ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: directionColor,
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
    required this.label,
    required this.color,
    this.value,
    this.valueWidget,
  });

  final String label;
  final String? value;
  final Color color;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        valueWidget ??
            Text(
              value ?? '',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
      ],
    );
  }
}

class _TrendBadge extends StatelessWidget {
  const _TrendBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatCurrency(double value) {
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(value);
}

String _formatCompactCurrency(double value) {
  final decimals = value >= 1000 ? 2 : value >= 1 ? 3 : 4;
  return NumberFormat.currency(symbol: '\$', decimalDigits: decimals).format(value);
}

String _formatSignedCurrency(double value) {
  final sign = value >= 0 ? '+' : '-';
  return '$sign${NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(value.abs())}';
}

String _formatMarketPercent(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}

String _formatAbbrev(double value) {
  if (value.abs() >= 1000000000) {
    return '${(value / 1000000000).toStringAsFixed(2)}B';
  }
  if (value.abs() >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(2)}M';
  }
  if (value.abs() >= 1000) {
    return '${(value / 1000).toStringAsFixed(2)}K';
  }
  return value.toStringAsFixed(2);
}

double _markVsEntryPercent(double mark, double entry) {
  if (entry == 0) return 0;
  return ((mark - entry) / entry) * 100;
}
