import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../portfolio/domain/entities/portfolio_position.dart';
import '../../domain/entities/market_ticker.dart';

Future<void> showAssetDetailSheet(
  BuildContext context, {
  required String symbol,
  MarketTicker? market,
  PortfolioPosition? position,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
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

class AssetDetailSheet extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isPositive = market?.isPositive ?? position?.isProfit ?? true;
    final changeColor = isPositive ? AppColors.profit : AppColors.loss;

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
                    _formatSignedCurrency(position!.unrealizedPnl),
                    style: TextStyle(
                      color: position!.isProfit ? AppColors.profit : AppColors.loss,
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
                  Row(
                    children: [
                      Expanded(
                        child: _DetailMetric(
                          label: 'MARK',
                          value: _formatCompactCurrency(
                            market?.lastPrice ?? position?.markPrice ?? 0,
                          ),
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: _DetailMetric(
                          label: '24H',
                          value: market == null
                              ? 'N/A'
                              : _formatMarketPercent(market!.changePercent),
                          color: changeColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: Sparkline(
                      points: market?.buildSparkline() ?? const [1, 1.1, 1.2, 1.1, 1.3, 1.5, 1.4],
                      color: changeColor,
                      height: 56,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailMetric(
                          label: 'SIZE',
                          value: position == null ? 'N/A' : position!.size.toStringAsFixed(4),
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: _DetailMetric(
                          label: 'ENTRY',
                          value: position == null
                              ? 'N/A'
                              : _formatCompactCurrency(position!.entryPrice),
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailMetric(
                          label: 'VOLUME 24H',
                          value: market == null ? 'N/A' : _formatAbbrev(market!.volume24h),
                          color: AppColors.primary,
                        ),
                      ),
                      Expanded(
                        child: _DetailMetric(
                          label: 'OPEN INT',
                          value: market?.openInterest == null
                              ? 'N/A'
                              : _formatAbbrev(market!.openInterest!),
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailMetric(
                          label: 'FUNDING',
                          value: market?.fundingRate == null
                              ? 'N/A'
                              : '${market!.fundingRate!.toStringAsFixed(4)}%',
                          color: AppColors.warning,
                        ),
                      ),
                      Expanded(
                        child: _DetailMetric(
                          label: 'LIQ PX',
                          value: position?.liquidationPrice == null
                              ? 'N/A'
                              : _formatCompactCurrency(position!.liquidationPrice!),
                          color: AppColors.loss,
                        ),
                      ),
                    ],
                  ),
                  if (position != null) ...[
                    const SizedBox(height: 12),
                    _DetailMetric(
                      label: 'MARGIN USED',
                      value: _formatCurrency(position!.marginUsed),
                      color: AppColors.warning,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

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
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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
