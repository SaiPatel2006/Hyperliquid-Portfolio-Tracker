class PortfolioPosition {
  const PortfolioPosition({
    required this.symbol,
    required this.size,
    required this.entryPrice,
    required this.markPrice,
    required this.unrealizedPnl,
    required this.liquidationPrice,
    required this.marginUsed,
  });

  final String symbol;
  final double size;
  final double entryPrice;
  final double markPrice;
  final double unrealizedPnl;
  final double? liquidationPrice;
  final double marginUsed;

  bool get isProfit => unrealizedPnl >= 0;

  double get liquidationDistancePercent {
    final liqPrice = liquidationPrice;
    if (liqPrice == null || markPrice == 0) return 0;
    return ((markPrice - liqPrice).abs() / markPrice) * 100;
  }
}
