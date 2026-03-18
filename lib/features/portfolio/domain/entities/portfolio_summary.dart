class PortfolioSummary {
  const PortfolioSummary({
    required this.netEquity,
    required this.withdrawable,
    required this.marginUsed,
    required this.totalNotional,
    required this.leverage,
    required this.marginUsagePercent,
    required this.liquidationBufferPercent,
  });

  final double netEquity;
  final double withdrawable;
  final double marginUsed;
  final double totalNotional;
  final double leverage;
  final double marginUsagePercent;
  final double liquidationBufferPercent;
}
