import 'portfolio_position.dart';
import 'portfolio_summary.dart';

class PortfolioSnapshot {
  const PortfolioSnapshot({
    required this.summary,
    required this.positions,
  });

  final PortfolioSummary summary;
  final List<PortfolioPosition> positions;
}
