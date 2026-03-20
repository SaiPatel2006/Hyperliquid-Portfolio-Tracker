import 'portfolio_position.dart';
import 'portfolio_summary.dart';
import 'spot_balance.dart';

class PortfolioSnapshot {
  const PortfolioSnapshot({
    required this.summary,
    required this.positions,
    required this.spotBalances,
  });

  final PortfolioSummary summary;
  final List<PortfolioPosition> positions;
  final List<SpotBalance> spotBalances;
}
