import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../market/domain/entities/market_ticker.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../portfolio/domain/entities/portfolio_snapshot.dart';
import '../../../portfolio/presentation/providers/portfolio_providers.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tickersAsync = ref.watch(marketTickersProvider);
    final activeWalletAddress = ref.watch(activeWalletAddressProvider);
    final portfolioAsync = activeWalletAddress == null
        ? null
        : ref.watch(portfolioSnapshotProvider(activeWalletAddress));

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dashboard',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Monitor the tape, wallet equity, and risk in one place.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LiveDot(),
                  SizedBox(width: 8),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (portfolioAsync == null)
          const _DashboardWalletHint()
        else
          portfolioAsync.when(
            data: (snapshot) {
              final address = activeWalletAddress!;
              return _EquityHeroCard(
                snapshot: snapshot,
                address: address,
              );
            },
            loading: () => const _DashboardLoadingCard(),
            error: (error, stackTrace) => _DashboardErrorCard(message: error.toString()),
          ),
        const SizedBox(height: 12),
        const SectionTitle(
          title: 'Signal Board',
          subtitle: 'Top majors with intraday momentum snapshots.',
        ),
        const SizedBox(height: 10),
        tickersAsync.when(
          data: (tickers) => _TickerStrip(
            tickers: _topTickers(tickers),
          ),
          loading: () => const _TickerLoadingState(),
          error: (error, stackTrace) => _MarketErrorState(
            message: error.toString(),
          ),
        ),
        const SizedBox(height: 18),
        const SectionTitle(
          title: 'Risk Overview',
          subtitle: 'Margin pressure and liquidation distance at a glance.',
        ),
        const SizedBox(height: 10),
        if (portfolioAsync == null)
          const _RiskHintCard()
        else
          portfolioAsync.when(
            data: (snapshot) => _RiskOverviewCard(snapshot: snapshot),
            loading: () => const _DashboardLoadingCard(),
            error: (error, stackTrace) => _DashboardErrorCard(message: error.toString()),
          ),
      ],
    );
  }
}

class _EquityHeroCard extends StatelessWidget {
  const _EquityHeroCard({
    required this.snapshot,
    required this.address,
  });

  final PortfolioSnapshot snapshot;
  final String address;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final openPnl = snapshot.positions.fold<double>(
      0,
      (sum, position) => sum + position.unrealizedPnl,
    );

    return TerminalCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'SYS :: ACCOUNT',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Text(
                _compactAddress(address),
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _formatPrice(snapshot.summary.netEquity),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'TOTAL NET EQUITY',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricPill(
                label: 'Open PnL',
                value: _formatSignedCurrency(openPnl),
                valueColor: openPnl >= 0 ? AppColors.profit : AppColors.loss,
              ),
              _MetricPill(
                label: 'Withdrawable',
                value: _formatPrice(snapshot.summary.withdrawable),
              ),
              _MetricPill(
                label: 'Margin Usage',
                value: '${snapshot.summary.marginUsagePercent.toStringAsFixed(1)}%',
                valueColor: AppColors.warning,
              ),
              _MetricPill(
                label: 'Leverage',
                value: '${snapshot.summary.leverage.toStringAsFixed(2)}x',
                valueColor: AppColors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TickerStrip extends StatelessWidget {
  const _TickerStrip({
    required this.tickers,
  });

  final List<MarketTicker> tickers;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: tickers
          .map(
            (ticker) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TerminalCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticker.symbol,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatPrice(ticker.lastPrice),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 92,
                      child: Sparkline(
                        points: ticker.buildSparkline(),
                        color: ticker.isPositive ? AppColors.profit : AppColors.loss,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      _formatPercent(ticker.changePercent),
                      style: TextStyle(
                        color: ticker.isPositive ? AppColors.profit : AppColors.loss,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _TickerLoadingState extends StatelessWidget {
  const _TickerLoadingState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (index) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: TerminalCard(
            child: SizedBox(height: 72),
          ),
        ),
      ),
    );
  }
}

class _MarketErrorState extends StatelessWidget {
  const _MarketErrorState({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      child: Text(
        'Unable to load market data.\n$message',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _RiskOverviewCard extends StatelessWidget {
  const _RiskOverviewCard({
    required this.snapshot,
  });

  final PortfolioSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _RiskGauge(
                  label: 'Margin Usage',
                  value: '${snapshot.summary.marginUsagePercent.toStringAsFixed(1)}%',
                  progress: (snapshot.summary.marginUsagePercent / 100).clamp(0, 1),
                  color: AppColors.warning,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _RiskGauge(
                  label: 'Liq. Proximity',
                  value: '${snapshot.summary.liquidationBufferPercent.toStringAsFixed(1)}%',
                  progress: (snapshot.summary.liquidationBufferPercent / 100).clamp(0, 1),
                  color: AppColors.loss,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _RiskSummaryRow(
            label: 'Cross Leverage',
            value: '${snapshot.summary.leverage.toStringAsFixed(2)}x',
          ),
          const SizedBox(height: 8),
          _RiskSummaryRow(
            label: 'Margin Used',
            value: _formatPrice(snapshot.summary.marginUsed),
          ),
          const SizedBox(height: 8),
          _RiskSummaryRow(
            label: 'Open Positions',
            value: '${snapshot.positions.length}',
          ),
        ],
      ),
    );
  }
}

class _RiskGauge extends StatelessWidget {
  const _RiskGauge({
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  final String label;
  final String value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: AppColors.surfaceAlt,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _DashboardWalletHint extends StatelessWidget {
  const _DashboardWalletHint();

  @override
  Widget build(BuildContext context) {
    return const TerminalCard(
      padding: EdgeInsets.all(14),
      child: Text(
        'Load a wallet in the Portfolio tab to populate live account equity and risk metrics here.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _RiskHintCard extends StatelessWidget {
  const _RiskHintCard();

  @override
  Widget build(BuildContext context) {
    return const TerminalCard(
      padding: EdgeInsets.all(14),
      child: Text(
        'Risk bars will activate after a wallet address is loaded.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _DashboardLoadingCard extends StatelessWidget {
  const _DashboardLoadingCard();

  @override
  Widget build(BuildContext context) {
    return const TerminalCard(
      padding: EdgeInsets.all(14),
      child: SizedBox(height: 92),
    );
  }
}

class _DashboardErrorCard extends StatelessWidget {
  const _DashboardErrorCard({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(14),
      child: Text(
        'Unable to load wallet metrics.\n$message',
        style: const TextStyle(color: AppColors.loss),
      ),
    );
  }
}

class _RiskSummaryRow extends StatelessWidget {
  const _RiskSummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: const BoxDecoration(
        color: AppColors.profit,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.profit,
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

List<MarketTicker> _topTickers(List<MarketTicker> tickers) {
  const symbols = ['BTC', 'ETH', 'SOL'];
  final filtered = tickers.where((ticker) => symbols.contains(ticker.symbol)).toList();
  filtered.sort((a, b) => symbols.indexOf(a.symbol).compareTo(symbols.indexOf(b.symbol)));
  return filtered;
}

String _formatPrice(double value) {
  final decimals = value >= 1000 ? 2 : value >= 1 ? 3 : 4;
  final formatter = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: decimals,
  );
  return formatter.format(value);
}

String _formatPercent(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}

String _formatSignedCurrency(double value) {
  final sign = value >= 0 ? '+' : '-';
  return '$sign${NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(value.abs())}';
}

String _compactAddress(String address) {
  if (address.length < 10) return address;
  return '${address.substring(0, 6)}...${address.substring(address.length - 4)}';
}
