class SpotBalance {
  const SpotBalance({
    required this.coin,
    required this.total,
    required this.hold,
    required this.entryNotional,
  });

  final String coin;
  final double total;
  final double hold;
  final double entryNotional;

  double get available => total - hold;
}
