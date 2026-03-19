import 'package:flutter_riverpod/flutter_riverpod.dart';

final watchlistProvider =
    NotifierProvider<WatchlistNotifier, Set<String>>(WatchlistNotifier.new);

class WatchlistNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void toggle(String symbol) {
    final next = <String>{...state};
    if (next.contains(symbol)) {
      next.remove(symbol);
    } else {
      next.add(symbol);
    }
    state = next;
  }
}
