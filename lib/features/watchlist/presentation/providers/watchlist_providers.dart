import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _watchlistKey = 'watchlist.symbols';

final watchlistProvider =
    NotifierProvider<WatchlistNotifier, Set<String>>(WatchlistNotifier.new);

class WatchlistNotifier extends Notifier<Set<String>> {
  bool _loaded = false;

  @override
  Set<String> build() {
    if (!_loaded) {
      _loaded = true;
      _restore();
    }
    return <String>{};
  }

  void toggle(String symbol) {
    final next = <String>{...state};
    if (next.contains(symbol)) {
      next.remove(symbol);
    } else {
      next.add(symbol);
    }
    state = next;
    _persist();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(_watchlistKey) ?? const <String>[];
    state = items.toSet();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_watchlistKey, state.toList()..sort());
  }
}
