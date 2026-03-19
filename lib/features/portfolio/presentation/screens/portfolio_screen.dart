import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../market/presentation/widgets/asset_detail_sheet.dart';
import '../../domain/entities/portfolio_position.dart';
import '../../domain/entities/portfolio_snapshot.dart';
import '../providers/portfolio_providers.dart';

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  late final TextEditingController _controller;
  String? _submittedAddress;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    final initialAddress = ref.read(activeWalletAddressProvider);
    _submittedAddress = initialAddress;
    _controller = TextEditingController(text: initialAddress ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim();
    final valid = RegExp(r'^0x[a-fA-F0-9]{40}$').hasMatch(raw);

    setState(() {
      if (!valid) {
        _validationMessage = 'Enter a valid 42-character public wallet address.';
        return;
      }

      _validationMessage = null;
      _submittedAddress = raw;
      ref.read(activeWalletAddressProvider.notifier).setAddress(raw);
    });
  }

  @override
  Widget build(BuildContext context) {
    final submittedAddress = _submittedAddress;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        const SectionTitle(
          title: 'Portfolio',
          subtitle: 'Read-only clearinghouse state with terminal-style scanning.',
        ),
        const SizedBox(height: 10),
        TerminalCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ADDRESS',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontFamily: 'monospace',
                      ),
                      decoration: const InputDecoration(
                        hintText: '0x........................................',
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: const Text('LOAD'),
                  ),
                ],
              ),
              if (_validationMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationMessage!,
                  style: const TextStyle(color: AppColors.warning),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (submittedAddress == null)
          const _PortfolioHint()
        else
          ref.watch(portfolioSnapshotProvider(submittedAddress)).when(
                data: (snapshot) => _PortfolioLoaded(
                  snapshot: snapshot,
                  address: submittedAddress,
                ),
                loading: () => const _PortfolioLoading(),
                error: (error, stackTrace) => _PortfolioError(message: error.toString()),
              ),
      ],
    );
  }
}

class _PortfolioHint extends StatelessWidget {
  const _PortfolioHint();

  @override
  Widget build(BuildContext context) {
    return const TerminalCard(
      padding: EdgeInsets.all(12),
      child: Text(
        'Enter a public Hyperliquid wallet address to fetch live account summary and open positions.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _PortfolioLoading extends StatelessWidget {
  const _PortfolioLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (index) => const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: TerminalCard(
            padding: EdgeInsets.all(12),
            child: SizedBox(height: 80),
          ),
        ),
      ),
    );
  }
}

class _PortfolioError extends StatelessWidget {
  const _PortfolioError({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Text(
        'Unable to load portfolio.\n$message',
        style: const TextStyle(color: AppColors.loss),
      ),
    );
  }
}

class _PortfolioLoaded extends ConsumerWidget {
  const _PortfolioLoaded({
    required this.snapshot,
    required this.address,
  });

  final PortfolioSnapshot snapshot;
  final String address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marketTickers = ref.watch(marketTickersProvider).maybeWhen(
          data: (tickers) => tickers,
          orElse: () => const [],
        );
    final Map<String, dynamic> marketBySymbol = {
      for (final ticker in marketTickers) ticker.symbol: ticker,
    };

    return Column(
      children: [
        TerminalCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LIVE ACCOUNT :: ${_compactAddress(address)}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      _formatCurrency(snapshot.summary.netEquity),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'LEV ${snapshot.summary.leverage.toStringAsFixed(2)}x',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'NET EQUITY',
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              _BarMetric(
                label: 'MARGIN USAGE',
                valueLabel: '${snapshot.summary.marginUsagePercent.toStringAsFixed(1)}%',
                value: (snapshot.summary.marginUsagePercent / 100).clamp(0, 1).toDouble(),
                color: AppColors.warning,
              ),
              const SizedBox(height: 10),
              _BarMetric(
                label: 'LIQ BUFFER',
                valueLabel: '${snapshot.summary.liquidationBufferPercent.toStringAsFixed(1)}%',
                value: (snapshot.summary.liquidationBufferPercent / 100).clamp(0, 1).toDouble(),
                color: AppColors.loss,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _InlineMetric(
                    label: 'WITHDRAWABLE',
                    value: _formatCurrency(snapshot.summary.withdrawable),
                    color: AppColors.profit,
                  ),
                  _InlineMetric(
                    label: 'MARGIN USED',
                    value: _formatCurrency(snapshot.summary.marginUsed),
                    color: AppColors.warning,
                  ),
                  _InlineMetric(
                    label: 'NOTIONAL',
                    value: _formatCurrency(snapshot.summary.totalNotional),
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'TIP :: tap any open position below for asset-level metrics.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _PositionTable(
          positions: snapshot.positions,
          marketBySymbol: marketBySymbol,
        ),
      ],
    );
  }
}

class _PositionTable extends StatelessWidget {
  const _PositionTable({
    required this.positions,
    required this.marketBySymbol,
  });

  final List<PortfolioPosition> positions;
  final Map<String, dynamic> marketBySymbol;

  @override
  Widget build(BuildContext context) {
    if (positions.isEmpty) {
      return const TerminalCard(
        padding: EdgeInsets.all(12),
        child: Text(
          'No open positions for this address.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(flex: 2, child: _HeaderCell('ASSET')),
              Expanded(child: _HeaderCell('SIZE')),
              Expanded(child: _HeaderCell('ENTRY')),
              Expanded(child: _HeaderCell('MARK')),
              Expanded(child: _HeaderCell('PNL', alignEnd: true)),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          ...positions.map(
            (position) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => showAssetDetailSheet(
                  context,
                  symbol: position.symbol,
                  market: marketBySymbol[position.symbol],
                  position: position,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          position.symbol,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(child: _ValueCell(position.size.toStringAsFixed(4))),
                      Expanded(child: _ValueCell(_formatCompactCurrency(position.entryPrice))),
                      Expanded(child: _ValueCell(_formatCompactCurrency(position.markPrice))),
                      Expanded(
                        child: _ValueCell(
                          _formatSignedCurrency(position.unrealizedPnl),
                          color: position.isProfit ? AppColors.profit : AppColors.loss,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.label, {this.alignEnd = false});

  final String label;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      textAlign: alignEnd ? TextAlign.end : TextAlign.start,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _ValueCell extends StatelessWidget {
  const _ValueCell(
    this.value, {
    this.color = AppColors.textPrimary,
    this.alignEnd = false,
  });

  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      textAlign: alignEnd ? TextAlign.end : TextAlign.start,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _BarMetric extends StatelessWidget {
  const _BarMetric({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.color,
  });

  final String label;
  final String valueLabel;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary)),
            const Spacer(),
            Text(
              valueLabel,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 10,
            backgroundColor: AppColors.surfaceAlt,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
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

String _formatSignedCurrency(double value) {
  final sign = value >= 0 ? '+' : '-';
  return '$sign${NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(value.abs())}';
}
