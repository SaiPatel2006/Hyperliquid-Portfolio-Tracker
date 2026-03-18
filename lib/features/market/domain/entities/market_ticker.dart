class MarketTicker {
  const MarketTicker({
    required this.symbol,
    required this.lastPrice,
    required this.previousDayPrice,
    required this.volume24h,
    this.markPrice,
    this.openInterest,
    this.fundingRate,
  });

  final String symbol;
  final double lastPrice;
  final double previousDayPrice;
  final double volume24h;
  final double? markPrice;
  final double? openInterest;
  final double? fundingRate;

  double get changePercent {
    if (previousDayPrice == 0) return 0;
    return ((lastPrice - previousDayPrice) / previousDayPrice) * 100;
  }

  bool get isPositive => changePercent >= 0;

  MarketTicker copyWith({
    double? lastPrice,
    double? previousDayPrice,
    double? volume24h,
    double? markPrice,
    double? openInterest,
    double? fundingRate,
  }) {
    return MarketTicker(
      symbol: symbol,
      lastPrice: lastPrice ?? this.lastPrice,
      previousDayPrice: previousDayPrice ?? this.previousDayPrice,
      volume24h: volume24h ?? this.volume24h,
      markPrice: markPrice ?? this.markPrice,
      openInterest: openInterest ?? this.openInterest,
      fundingRate: fundingRate ?? this.fundingRate,
    );
  }

  List<double> buildSparkline() {
    final seed = symbol.codeUnits.fold<int>(0, (sum, value) => sum + value);
    final baseline = lastPrice == 0 ? 1 : lastPrice;
    final amplitude = baseline * 0.008;

    return List<double>.generate(9, (index) {
      final phase = (seed % 11) * 0.17;
      final directionBias = isPositive ? 1 : -1;
      final wave = ((index + 1) * 0.42 + phase);
      final offset = amplitude * directionBias * (index / 10);
      return baseline + offset + amplitude * 0.35 * (wave % 1.7);
    });
  }
}
