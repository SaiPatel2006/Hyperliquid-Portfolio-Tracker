import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/connection_badge.dart';
import '../../../../shared/presentation/widgets/price_flash_text.dart';
import '../../../../shared/presentation/widgets/sparkline.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../market/domain/entities/market_ticker.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../portfolio/presentation/providers/portfolio_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../shell/presentation/providers/shell_providers.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late final TextEditingController _controller;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    final initialAddress = ref.read(activeWalletAddressProvider);
    _controller = TextEditingController(text: initialAddress ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startTracking() {
    final raw = _controller.text.trim();
    final valid = RegExp(r'^0x[a-fA-F0-9]{40}$').hasMatch(raw);

    setState(() {
      if (!valid) {
        _validationMessage = 'Enter a valid 42-character public wallet address.';
        return;
      }

      _validationMessage = null;
      ref.read(activeWalletAddressProvider.notifier).setAddress(raw);
      ref.read(shellTabIndexProvider.notifier).setIndex(2);
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeWallet = ref.watch(activeWalletAddressProvider);
    final marketTickersAsync = ref.watch(marketTickersProvider);
    final portfolioAsync = ref.watch(activePortfolioSnapshotProvider);
    final settings = ref.watch(appSettingsProvider);
    final recentWallets = ref.watch(recentWalletsProvider);
    final connectionStatus = ref.watch(marketConnectionStatusProvider);
    final breadth = ref.watch(marketBreadthProvider);
    final topGainers = ref.watch(topGainersProvider);
    final topLosers = ref.watch(topLosersProvider);
    final heatmapTickers = ref.watch(heatmapTickersProvider);
    final alerts = ref.watch(marketAlertsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 120),
      children: [
        Text(
          'Hyperliquid Portfolio Terminal',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Text(
                'Load a public wallet and monitor equity, risk, and open positions in a live trading workspace.',
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
            ),
            const SizedBox(width: 10),
            ConnectionBadge(status: connectionStatus),
          ],
        ),
        const SizedBox(height: 14),
        TerminalCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  _LiveDot(),
                  SizedBox(width: 8),
                  Text(
                    'LIVE TRACKING BOOT',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'PUBLIC WALLET ADDRESS',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontFamily: 'monospace',
                ),
                decoration: InputDecoration(
                  hintText: '0x........................................',
                  helperText: activeWallet == null
                      ? 'Read-only wallet lookup. No signing or trade execution.'
                      : 'Currently tracking ${_compactAddress(activeWallet)}',
                ),
                onSubmitted: (_) => _startTracking(),
              ),
              if (_validationMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationMessage!,
                  style: const TextStyle(color: AppColors.warning),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _startTracking,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(activeWallet == null ? 'START TRACKING' : 'SWITCH WALLET'),
                    ),
                  ),
                ],
              ),
              if (activeWallet != null) ...[
                const SizedBox(height: 10),
                Text(
                  'ACTIVE :: ${_compactAddress(activeWallet)}',
                  style: const TextStyle(color: AppColors.profit),
                ),
              ],
              if (recentWallets.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'RECENT WALLETS',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: recentWallets
                      .map(
                        (address) => ActionChip(
                          label: Text(_compactAddress(address)),
                          onPressed: () {
                            _controller.text = address;
                            ref.read(activeWalletAddressProvider.notifier).setAddress(address);
                            ref.read(shellTabIndexProvider.notifier).setIndex(2);
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        if (settings.showLiveMajors) ...[
          const SizedBox(height: 12),
          marketTickersAsync.when(
            data: (tickers) => _LiveTickerStrip(
              tickers: _topTickers(tickers),
            ),
            loading: () => const _LoadingPanel(height: 90),
            error: (error, stackTrace) => _ErrorPanel(
              message: 'Unable to load live majors.\n$error',
            ),
          ),
          const SizedBox(height: 12),
        ],
        _HeatmapStrip(tickers: heatmapTickers),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FeaturePanel(
                title: 'Net Equity',
                subtitle: 'Live account value with portfolio summary and withdrawable balance.',
                accent: AppColors.primary,
                onTap: () {
                  ref.read(portfolioFocusProvider.notifier).focus(PortfolioFocusTarget.summary);
                  ref.read(shellTabIndexProvider.notifier).setIndex(2);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FeaturePanel(
                title: 'Open Positions',
                subtitle: 'Tap positions for mark, funding, volume, and liquidation context.',
                accent: AppColors.profit,
                onTap: () {
                  ref.read(portfolioFocusProvider.notifier).focus(PortfolioFocusTarget.positions);
                  ref.read(shellTabIndexProvider.notifier).setIndex(2);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FeaturePanel(
                title: 'Risk Monitor',
                subtitle: 'Margin usage, leverage, and liquidation proximity in one view.',
                accent: AppColors.warning,
                onTap: () {
                  ref.read(portfolioFocusProvider.notifier).focus(PortfolioFocusTarget.risk);
                  ref.read(shellTabIndexProvider.notifier).setIndex(2);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _HomeMarketPulse(
          breadth: breadth,
          topGainer: topGainers.isNotEmpty ? topGainers.first : null,
          topLoser: topLosers.isNotEmpty ? topLosers.first : null,
        ),
        const SizedBox(height: 12),
        _AlertsSummary(alerts: alerts),
        const SizedBox(height: 12),
        portfolioAsync.when(
          data: (snapshot) {
            if (snapshot == null || activeWallet == null) {
              return _StatusPanel(
                status: connectionStatus,
                latency: connectionStatus == 'connected' ? 'low' : 'standby',
                wallet: 'not loaded',
              );
            }
            return _StatusPanel(
              status: connectionStatus,
              latency: connectionStatus == 'connected' ? 'low' : 'syncing',
              wallet: _compactAddress(activeWallet),
              netEquity: _formatCurrency(snapshot.summary.netEquity),
              marginUsage: '${snapshot.summary.marginUsagePercent.toStringAsFixed(1)}%',
              positions: '${snapshot.positions.length}',
            );
          },
          loading: () => _StatusPanel(
            status: connectionStatus,
            latency: 'syncing',
            wallet: 'resolving wallet',
          ),
          error: (error, stackTrace) => _ErrorPanel(
            message: _walletErrorMessage(error),
          ),
        ),
      ],
    );
  }
}

class _HeatmapStrip extends StatelessWidget {
  const _HeatmapStrip({
    required this.tickers,
  });

  final List<MarketTicker> tickers;

  @override
  Widget build(BuildContext context) {
    if (tickers.isEmpty) {
      return const SizedBox.shrink();
    }

    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'HEATMAP',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tickers
                .map(
                  (ticker) => _HeatmapCell(ticker: ticker),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _HeatmapCell extends StatelessWidget {
  const _HeatmapCell({
    required this.ticker,
  });

  final MarketTicker ticker;

  @override
  Widget build(BuildContext context) {
    final strength = (ticker.changePercent.abs() / 5).clamp(0.12, 0.9);
    final color = ticker.isPositive ? AppColors.profit : AppColors.loss;

    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: strength * 0.22),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: strength * 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ticker.symbol,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatPercent(ticker.changePercent),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertsSummary extends StatelessWidget {
  const _AlertsSummary({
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
            'LIVE ALERTS',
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
                  Text(
                    '> ',
                    style: TextStyle(
                      color: alert.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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

class _LiveTickerStrip extends StatelessWidget {
  const _LiveTickerStrip({
    required this.tickers,
  });

  final List<MarketTicker> tickers;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LIVE MAJORS',
            style: TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          ...tickers.map(
            (ticker) {
              final changeColor = ticker.isPositive ? AppColors.profit : AppColors.loss;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        ticker.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    SizedBox(
                      width: 110,
                      child: PriceFlashText(
                        value: ticker.lastPrice,
                        text: _formatCompactCurrency(ticker.lastPrice),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 28,
                        child: Sparkline(
                          points: ticker.buildSparkline(),
                          color: changeColor,
                          height: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 64,
                      child: Text(
                        _formatPercent(ticker.changePercent),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: changeColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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

class _FeaturePanel extends StatelessWidget {
  const _FeaturePanel({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: TerminalCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.35,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Open',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeMarketPulse extends StatelessWidget {
  const _HomeMarketPulse({
    required this.breadth,
    required this.topGainer,
    required this.topLoser,
  });

  final MarketBreadth breadth;
  final MarketTicker? topGainer;
  final MarketTicker? topLoser;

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
              _PulseCell(
                label: 'ADV',
                value: '${breadth.advancers}',
                color: AppColors.profit,
              ),
              _PulseCell(
                label: 'DEC',
                value: '${breadth.decliners}',
                color: AppColors.loss,
              ),
              _PulseCell(
                label: 'AVG',
                value: _formatPercent(breadth.averageChange),
                color: breadth.averageChange >= 0 ? AppColors.profit : AppColors.loss,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MoverHighlight(
                  title: 'Leader',
                  ticker: topGainer,
                  accent: AppColors.profit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MoverHighlight(
                  title: 'Lagger',
                  ticker: topLoser,
                  accent: AppColors.loss,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PulseCell extends StatelessWidget {
  const _PulseCell({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: const TextStyle(color: AppColors.textMuted),
          ),
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _MoverHighlight extends StatelessWidget {
  const _MoverHighlight({
    required this.title,
    required this.ticker,
    required this.accent,
  });

  final String title;
  final MarketTicker? ticker;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: ticker == null
          ? const Text(
              'Waiting for data...',
              style: TextStyle(color: AppColors.textSecondary),
            )
          : Column(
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
                Text(
                  ticker!.symbol,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatPercent(ticker!.changePercent),
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.status,
    required this.latency,
    required this.wallet,
    this.netEquity = 'n/a',
    this.marginUsage = 'n/a',
    this.positions = 'n/a',
  });

  final String status;
  final String latency;
  final String wallet;
  final String netEquity;
  final String marginUsage;
  final String positions;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SYSTEM STATUS',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          _StatusRow(label: 'feed', value: status),
          const SizedBox(height: 6),
          _StatusRow(label: 'latency', value: latency),
          const SizedBox(height: 6),
          _StatusRow(label: 'wallet', value: wallet),
          const SizedBox(height: 6),
          _StatusRow(label: 'net_equity', value: netEquity),
          const SizedBox(height: 6),
          _StatusRow(label: 'margin_usage', value: marginUsage),
          const SizedBox(height: 6),
          _StatusRow(label: 'positions', value: positions),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        const Text(': ', style: TextStyle(color: AppColors.textMuted)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel({
    required this.height,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: SizedBox(height: height),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.loss),
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: AppColors.profit,
        shape: BoxShape.circle,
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

String _compactAddress(String address) {
  if (address.length < 10) return address;
  return '${address.substring(0, 6)}...${address.substring(address.length - 4)}';
}

String _formatCurrency(double value) {
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(value);
}

String _formatCompactCurrency(double value) {
  final decimals = value >= 1000 ? 2 : value >= 1 ? 3 : 4;
  return NumberFormat.currency(symbol: '\$', decimalDigits: decimals).format(value);
}

String _formatPercent(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}

String _walletErrorMessage(Object error) {
  final raw = error.toString();
  if (raw.contains('FormatException')) {
    return 'Wallet lookup failed.\nUnexpected response shape from Hyperliquid.';
  }
  if (raw.contains('404') || raw.contains('null')) {
    return 'Wallet lookup failed.\nThis wallet may not have an active Hyperliquid state yet.';
  }
  return 'Wallet lookup failed.\n$raw';
}
