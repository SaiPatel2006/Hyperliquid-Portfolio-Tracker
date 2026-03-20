import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/price_flash_text.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../market/presentation/widgets/asset_detail_sheet.dart';
import '../../domain/entities/portfolio_position.dart';
import '../../domain/entities/portfolio_snapshot.dart';
import '../../domain/entities/spot_balance.dart';
import '../providers/portfolio_providers.dart';

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  late final TextEditingController _controller;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _summaryKey = GlobalKey();
  final GlobalKey _riskKey = GlobalKey();
  final GlobalKey _positionsKey = GlobalKey();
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
    _scrollController.dispose();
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
      ref.read(activeWalletAddressProvider.notifier).setAddress(raw);
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeWallet = ref.watch(activeWalletAddressProvider);
    final activePortfolioAsync = ref.watch(activePortfolioSnapshotProvider);
    final recentWallets = ref.watch(recentWalletsProvider);
    final focusTarget = ref.watch(portfolioFocusProvider);

    void maybeFocus() {
      if (focusTarget == null) return;
      final targetContext = switch (focusTarget) {
        PortfolioFocusTarget.summary => _summaryKey.currentContext,
        PortfolioFocusTarget.risk => _riskKey.currentContext,
        PortfolioFocusTarget.positions => _positionsKey.currentContext,
      };
      if (targetContext == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          alignment: 0.08,
        );
        ref.read(portfolioFocusProvider.notifier).clear();
      });
    }

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        const SectionTitle(
          title: 'Portfolio',
          subtitle: 'Read-only clearinghouse state with terminal-style scanning.',
          trailing: Icon(Icons.account_balance_wallet_rounded, color: AppColors.accent),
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
                    child: Text(activeWallet == null ? 'LOAD' : 'RELOAD'),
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
              if (recentWallets.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'RECENT',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    letterSpacing: 1.1,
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
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        activePortfolioAsync.when(
          data: (snapshot) {
            if (snapshot == null || activeWallet == null) {
              return const _PortfolioHint();
            }
            if (snapshot.positions.isEmpty && snapshot.summary.netEquity == 0) {
              return const _PortfolioEmptyState(
                message:
                    'Wallet loaded, but no active Hyperliquid portfolio state was found. Try another address or check if this wallet has open positions/funds on Hyperliquid.',
              );
            }
            maybeFocus();
            return _PortfolioLoaded(
              summaryKey: _summaryKey,
              riskKey: _riskKey,
              positionsKey: _positionsKey,
              snapshot: snapshot,
              address: activeWallet,
            );
          },
          loading: () => const _PortfolioLoading(),
          error: (error, stackTrace) => _PortfolioError(
            message: _walletStateErrorMessage(error),
          ),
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
    return const TerminalCard(
      padding: EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LOADING PORTFOLIO',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Fetching clearinghouse state and open positions from Hyperliquid...',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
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
        message,
        style: const TextStyle(color: AppColors.loss),
      ),
    );
  }
}

class _PortfolioEmptyState extends StatelessWidget {
  const _PortfolioEmptyState({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

enum _PositionSortOption {
  biggestWinner,
  biggestLoser,
  size,
  risk,
}

class _PortfolioLoaded extends ConsumerStatefulWidget {
  const _PortfolioLoaded({
    required this.summaryKey,
    required this.riskKey,
    required this.positionsKey,
    required this.snapshot,
    required this.address,
  });

  final GlobalKey summaryKey;
  final GlobalKey riskKey;
  final GlobalKey positionsKey;
  final PortfolioSnapshot snapshot;
  final String address;

  @override
  ConsumerState<_PortfolioLoaded> createState() => _PortfolioLoadedState();
}

class _PortfolioLoadedState extends ConsumerState<_PortfolioLoaded> {
  _PositionSortOption _sortOption = _PositionSortOption.biggestWinner;

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final address = widget.address;
    final marketBySymbol = ref.watch(marketTickerMapProvider);
    final sortedPositions = [...snapshot.positions]..sort((a, b) {
      return switch (_sortOption) {
        _PositionSortOption.biggestWinner => b.unrealizedPnl.compareTo(a.unrealizedPnl),
        _PositionSortOption.biggestLoser => a.unrealizedPnl.compareTo(b.unrealizedPnl),
        _PositionSortOption.size => b.size.abs().compareTo(a.size.abs()),
        _PositionSortOption.risk =>
          a.liquidationDistancePercent.compareTo(b.liquidationDistancePercent),
      };
    });

    return Column(
      children: [
        TerminalCard(
          key: widget.summaryKey,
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
                    child: PriceFlashText(
                      value: snapshot.summary.netEquity,
                      text: _formatCurrency(snapshot.summary.netEquity),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'LEV ${snapshot.summary.leverage.toStringAsFixed(2)}x',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _PortfolioHealthDial(snapshot: snapshot),
                      ],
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
              Container(
                key: widget.riskKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                  ],
                ),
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
                  _InlineMetric(
                    label: 'RISK',
                    value: _riskLabel(snapshot),
                    color: _riskColor(snapshot),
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
        Container(
          key: widget.positionsKey,
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PositionSortChip(
                label: 'Biggest Winner',
                selected: _sortOption == _PositionSortOption.biggestWinner,
                onTap: () => setState(() => _sortOption = _PositionSortOption.biggestWinner),
              ),
              _PositionSortChip(
                label: 'Biggest Loser',
                selected: _sortOption == _PositionSortOption.biggestLoser,
                onTap: () => setState(() => _sortOption = _PositionSortOption.biggestLoser),
              ),
              _PositionSortChip(
                label: 'Size',
                selected: _sortOption == _PositionSortOption.size,
                onTap: () => setState(() => _sortOption = _PositionSortOption.size),
              ),
              _PositionSortChip(
                label: 'Risk',
                selected: _sortOption == _PositionSortOption.risk,
                onTap: () => setState(() => _sortOption = _PositionSortOption.risk),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _PositionTable(
          positions: sortedPositions,
          marketBySymbol: marketBySymbol,
        ),
        const SizedBox(height: 10),
        _PortfolioInsights(
          snapshot: snapshot,
          positions: sortedPositions,
        ),
        const SizedBox(height: 10),
        _SpotBalancesTable(balances: snapshot.spotBalances),
      ],
    );
  }
}

class _PortfolioInsights extends StatelessWidget {
  const _PortfolioInsights({
    required this.snapshot,
    required this.positions,
  });

  final PortfolioSnapshot snapshot;
  final List<PortfolioPosition> positions;

  @override
  Widget build(BuildContext context) {
    final bestPosition = positions.isEmpty
        ? null
        : positions.reduce((a, b) => a.unrealizedPnl >= b.unrealizedPnl ? a : b);
    final worstPosition = positions.isEmpty
        ? null
        : positions.reduce((a, b) => a.unrealizedPnl <= b.unrealizedPnl ? a : b);
    final largestPosition = positions.isEmpty
        ? null
        : positions.reduce(
            (a, b) =>
                (a.size.abs() * a.markPrice) >= (b.size.abs() * b.markPrice) ? a : b,
          );
    final topSpot = snapshot.spotBalances.isEmpty
        ? null
        : snapshot.spotBalances.reduce(
            (a, b) => a.entryNotional >= b.entryNotional ? a : b,
          );

    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PORTFOLIO INSIGHTS',
            style: TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _InsightTile(
                label: 'Best PnL',
                value: bestPosition == null
                    ? 'No positions'
                    : '${bestPosition.symbol} ${_formatSignedCurrency(bestPosition.unrealizedPnl)}',
                color: bestPosition == null
                    ? AppColors.textSecondary
                    : (bestPosition.isProfit ? AppColors.profit : AppColors.loss),
              ),
              _InsightTile(
                label: 'Worst PnL',
                value: worstPosition == null
                    ? 'No positions'
                    : '${worstPosition.symbol} ${_formatSignedCurrency(worstPosition.unrealizedPnl)}',
                color: worstPosition == null
                    ? AppColors.textSecondary
                    : (worstPosition.isProfit ? AppColors.profit : AppColors.loss),
              ),
              _InsightTile(
                label: 'Largest Position',
                value: largestPosition == null
                    ? 'No positions'
                    : '${largestPosition.symbol} ${_formatCurrency(largestPosition.size.abs() * largestPosition.markPrice)}',
                color: AppColors.primary,
              ),
              _InsightTile(
                label: 'Top Spot Asset',
                value: topSpot == null
                    ? 'No balances'
                    : '${topSpot.coin} ${_formatCurrency(topSpot.entryNotional)}',
                color: AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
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
      width: 150,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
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
                      Expanded(
                        child: PriceFlashText(
                          value: position.markPrice,
                          text: _formatCompactCurrency(position.markPrice),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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

class _PositionSortChip extends StatelessWidget {
  const _PositionSortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _PortfolioHealthDial extends StatelessWidget {
  const _PortfolioHealthDial({
    required this.snapshot,
  });

  final PortfolioSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final riskValue = _riskValue(snapshot);
    final color = _riskColor(snapshot);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: 64,
          height: 64,
          child: CustomPaint(
            painter: _DialPainter(
              progress: riskValue,
              color: color,
            ),
            child: Center(
              child: Text(
                '${(riskValue * 100).round()}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'HEALTH',
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;
    final base = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final active = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.75,
      math.pi * 1.5,
      false,
      base,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.75,
      math.pi * 1.5 * progress.clamp(0, 1),
      false,
      active,
    );
  }

  @override
  bool shouldRepaint(covariant _DialPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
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

class _SpotBalancesTable extends StatelessWidget {
  const _SpotBalancesTable({
    required this.balances,
  });

  final List<SpotBalance> balances;

  @override
  Widget build(BuildContext context) {
    if (balances.isEmpty) {
      return const TerminalCard(
        padding: EdgeInsets.all(12),
        child: Text(
          'No spot balances found for this wallet.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return TerminalCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SPOT HOLDINGS',
            style: TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(flex: 2, child: _HeaderCell('ASSET')),
              Expanded(child: _HeaderCell('TOTAL')),
              Expanded(child: _HeaderCell('HOLD')),
              Expanded(child: _HeaderCell('AVAIL')),
              Expanded(child: _HeaderCell('ENTRY', alignEnd: true)),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          ...balances.map(
            (balance) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      balance.coin,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(child: _ValueCell(_formatTokenAmount(balance.total))),
                  Expanded(child: _ValueCell(_formatTokenAmount(balance.hold))),
                  Expanded(child: _ValueCell(_formatTokenAmount(balance.available))),
                  Expanded(
                    child: _ValueCell(
                      _formatCurrency(balance.entryNotional),
                      alignEnd: true,
                      color: AppColors.textSecondary,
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

String _formatTokenAmount(double value) {
  if (value == value.roundToDouble()) {
    return value.toStringAsFixed(0);
  }
  return value.toStringAsFixed(4);
}

String _walletStateErrorMessage(Object error) {
  final raw = error.toString();
  if (raw.contains('FormatException')) {
    return 'Unable to load portfolio.\nHyperliquid returned an unexpected portfolio response.';
  }
  if (raw.contains('404') || raw.contains('null')) {
    return 'Unable to load portfolio.\nThis wallet may not have an active Hyperliquid portfolio yet.';
  }
  return 'Unable to load portfolio.\n$raw';
}

String _riskLabel(PortfolioSnapshot snapshot) {
  if (snapshot.summary.marginUsagePercent >= 75 ||
      snapshot.summary.liquidationBufferPercent <= 10) {
    return 'HIGH';
  }
  if (snapshot.summary.marginUsagePercent >= 45 ||
      snapshot.summary.liquidationBufferPercent <= 20) {
    return 'MED';
  }
  return 'LOW';
}

Color _riskColor(PortfolioSnapshot snapshot) {
  return switch (_riskLabel(snapshot)) {
    'HIGH' => AppColors.loss,
    'MED' => AppColors.warning,
    _ => AppColors.profit,
  };
}

double _riskValue(PortfolioSnapshot snapshot) {
  final marginRisk = (snapshot.summary.marginUsagePercent / 100).clamp(0, 1).toDouble();
  final liqSafety = (snapshot.summary.liquidationBufferPercent / 100).clamp(0, 1).toDouble();
  return ((1 - marginRisk) * 0.55 + liqSafety * 0.45).clamp(0, 1);
}
