import 'package:flutter/material.dart';

import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: const [
        SectionTitle(
          title: 'Settings',
          subtitle: 'Theme, alerts, and execution preferences will live here later.',
        ),
        SizedBox(height: 12),
        TerminalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Preview Shell',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'This tab is intentionally light for now. We can expand it after the core real-time features are complete.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
