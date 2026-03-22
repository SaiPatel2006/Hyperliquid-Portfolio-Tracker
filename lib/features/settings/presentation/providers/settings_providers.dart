import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeModeKey = 'settings.theme_mode';
const _compactMarketsKey = 'settings.compact_markets';
const _showLiveMajorsKey = 'settings.show_live_majors';

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(AppSettingsNotifier.new);

class AppSettingsState {
  const AppSettingsState({
    required this.themeMode,
    required this.compactMarkets,
    required this.showLiveMajors,
  });

  final ThemeMode themeMode;
  final bool compactMarkets;
  final bool showLiveMajors;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    bool? compactMarkets,
    bool? showLiveMajors,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      compactMarkets: compactMarkets ?? this.compactMarkets,
      showLiveMajors: showLiveMajors ?? this.showLiveMajors,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  bool _loaded = false;

  @override
  AppSettingsState build() {
    if (!_loaded) {
      _loaded = true;
      _restore();
    }

    return const AppSettingsState(
      themeMode: ThemeMode.dark,
      compactMarkets: true,
      showLiveMajors: true,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _persist();
  }

  void setCompactMarkets(bool value) {
    state = state.copyWith(compactMarkets: value);
    _persist();
  }

  void setShowLiveMajors(bool value) {
    state = state.copyWith(showLiveMajors: value);
    _persist();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themeModeKey);

    state = state.copyWith(
      themeMode: switch (savedTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => state.themeMode,
      },
      compactMarkets: prefs.getBool(_compactMarketsKey) ?? state.compactMarkets,
      showLiveMajors: prefs.getBool(_showLiveMajorsKey) ?? state.showLiveMajors,
    );
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _themeModeKey,
      switch (state.themeMode) {
        ThemeMode.light => 'light',
        _ => 'dark',
      },
    );
    await prefs.setBool(_compactMarketsKey, state.compactMarkets);
    await prefs.setBool(_showLiveMajorsKey, state.showLiveMajors);
  }
}
