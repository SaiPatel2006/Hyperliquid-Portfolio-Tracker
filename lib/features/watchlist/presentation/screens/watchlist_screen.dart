import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const watchlist = [
      ('BTC', '\$108,422.10', '+3.82%', AppColors.profit),
      ('ETH', '\$5,821.42', '+1.47%', AppColors.profit),
      ('SOL', '\$246.33', '-2.13%', AppColors.loss),
      ('HYPE', '\$31.82', '+8.12%', AppColors.profit),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        const SectionTitle(
          title: 'Watchlist',
          subtitle: 'Fast scan favorites with price and change in one glance.',
        ),
        const SizedBox(height: 12),
        ...watchlist.map(
          (asset) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TerminalCard(
              child: Row(
                children: [
                  Text(
                    asset.$1,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const Spacer(),
                  Text(
                    asset.$2,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    asset.$3,
                    style: TextStyle(
                      color: asset.$4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
