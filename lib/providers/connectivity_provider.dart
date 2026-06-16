import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Emits `true` when the device has any network interface active.
/// Does NOT guarantee internet reachability — for an assignment this is fine.
class ConnectivityNotifier extends StateNotifier<bool> {
  ConnectivityNotifier() : super(false) {
    _init();
  }

  late final StreamSubscription<List<ConnectivityResult>> _sub;

  Future<void> _init() async {
    // Seed state immediately
    final results = await Connectivity().checkConnectivity();
    state = _isOnline(results);

    // Then listen for changes
    _sub = Connectivity().onConnectivityChanged.listen((results) {
      state = _isOnline(results);
    });
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any((r) =>
    r == ConnectivityResult.mobile ||
        r == ConnectivityResult.wifi ||
        r == ConnectivityResult.ethernet);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final connectivityProvider = StateNotifierProvider<ConnectivityNotifier, bool>(
      (ref) => ConnectivityNotifier(),
);