import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  @override
  AppSettingsState build() {
    return const AppSettingsState(
      themeMode: ThemeMode.dark,
      compactMarkets: true,
      showLiveMajors: true,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setCompactMarkets(bool value) {
    state = state.copyWith(compactMarkets: value);
  }

  void setShowLiveMajors(bool value) {
    state = state.copyWith(showLiveMajors: value);
  }
}
