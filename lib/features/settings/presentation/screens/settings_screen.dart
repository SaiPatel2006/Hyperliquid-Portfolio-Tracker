import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/presentation/widgets/section_title.dart';
import '../../../../shared/presentation/widgets/terminal_card.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 120),
      children: [
        const SectionTitle(
          title: 'Settings',
          subtitle: 'Theme, density, and surface behavior for the terminal shell.',
          trailing: Icon(Icons.tune_rounded),
        ),
        const SizedBox(height: 12),
        TerminalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Appearance',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) {
                  ref.read(appSettingsProvider.notifier).setThemeMode(selection.first);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TerminalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Behavior',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              _SettingToggle(
                label: 'Compact Markets Rows',
                subtitle: settings.compactMarkets
                    ? 'Markets use tighter rows for higher information density.'
                    : 'Markets use larger rows with more spacing and bigger sparklines.',
                value: settings.compactMarkets,
                onChanged: (value) {
                  ref.read(appSettingsProvider.notifier).setCompactMarkets(value);
                },
              ),
              Divider(height: 16, color: theme.dividerColor),
              _SettingToggle(
                label: 'Show Live Majors on Home',
                subtitle: settings.showLiveMajors
                    ? 'BTC / ETH / SOL live strip is visible on the Home screen.'
                    : 'Home stays focused on wallet onboarding and status panels only.',
                value: settings.showLiveMajors,
                onChanged: (value) {
                  ref.read(appSettingsProvider.notifier).setShowLiveMajors(value);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TerminalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recommended',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Dark mode + compact markets is the strongest fit for the terminal-style design.',
                style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingToggle extends StatelessWidget {
  const _SettingToggle({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
