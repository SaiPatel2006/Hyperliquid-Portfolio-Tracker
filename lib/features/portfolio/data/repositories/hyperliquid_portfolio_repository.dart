import 'package:dio/dio.dart';

import '../../../../core/network/hyperliquid_api.dart';
import '../../domain/entities/portfolio_position.dart';
import '../../domain/entities/portfolio_snapshot.dart';
import '../../domain/entities/portfolio_summary.dart';
import '../../domain/repositories/portfolio_repository.dart';

class HyperliquidPortfolioRepository implements PortfolioRepository {
  HyperliquidPortfolioRepository({
    Dio? dio,
  }) : _dio = dio ?? Dio();

  final Dio _dio;

  @override
  Future<PortfolioSnapshot> getPortfolioSnapshot(String address) async {
    final response = await _dio.post<dynamic>(
      HyperliquidApi.infoUrl,
      data: {
        'type': 'clearinghouseState',
        'user': address,
      },
      options: Options(headers: {'Content-Type': 'application/json'}),
    );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected clearinghouseState response shape');
    }

    final marginSummary = data['marginSummary'];
    if (marginSummary is! Map<String, dynamic>) {
      throw const FormatException('Missing marginSummary in portfolio response');
    }

    final rawPositions = data['assetPositions'];
    final positions = <PortfolioPosition>[];

    if (rawPositions is List) {
      for (final rawPositionWrapper in rawPositions) {
        if (rawPositionWrapper is! Map) continue;
        final rawPosition = rawPositionWrapper['position'];
        if (rawPosition is! Map) continue;

        final symbol = rawPosition['coin']?.toString();
        final size = _toDouble(rawPosition['szi']) ?? 0;
        final entryPrice = _toDouble(rawPosition['entryPx']) ?? 0;
        final positionValue = _toDouble(rawPosition['positionValue']) ?? 0;
        final markPrice = size == 0 ? 0.0 : (positionValue.abs() / size.abs()).toDouble();

        if (symbol == null || symbol.isEmpty || size == 0) continue;

        positions.add(
          PortfolioPosition(
            symbol: symbol,
            size: size,
            entryPrice: entryPrice,
            markPrice: markPrice,
            unrealizedPnl: _toDouble(rawPosition['unrealizedPnl']) ?? 0,
            liquidationPrice: _toDouble(rawPosition['liquidationPx']),
            marginUsed: _toDouble(rawPosition['marginUsed']) ?? 0,
          ),
        );
      }
    }

    final netEquity = _toDouble(marginSummary['accountValue']) ?? 0;
    final totalNotional = _toDouble(marginSummary['totalNtlPos']) ?? 0;
    final marginUsed = _toDouble(marginSummary['totalMarginUsed']) ?? 0;
    final withdrawable = _toDouble(data['withdrawable']) ?? 0;
    final leverage = netEquity == 0 ? 0.0 : (totalNotional / netEquity).toDouble();
    final marginUsagePercent =
        netEquity == 0 ? 0.0 : ((marginUsed / netEquity) * 100).toDouble();

    final double liquidationBufferPercent = positions.isEmpty
        ? 0
        : positions
            .map((position) => position.liquidationDistancePercent)
            .reduce((current, next) => current < next ? current : next);

    return PortfolioSnapshot(
      summary: PortfolioSummary(
        netEquity: netEquity,
        withdrawable: withdrawable,
        marginUsed: marginUsed,
        totalNotional: totalNotional,
        leverage: leverage,
        marginUsagePercent: marginUsagePercent,
        liquidationBufferPercent: liquidationBufferPercent,
      ),
      positions: positions,
    );
  }

  double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
