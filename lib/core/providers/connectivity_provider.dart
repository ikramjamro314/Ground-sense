import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final connectivityProvider = Provider<Connectivity>((ref) {
  return Connectivity();
});

/// Stream of boolean online status (true = connected to wifi/mobile/ethernet)
final isOnlineStreamProvider = StreamProvider<bool>((ref) async* {
  final connectivity = ref.watch(connectivityProvider);

  // Check initial state
  try {
    final initial = await connectivity.checkConnectivity();
    yield initial.any((r) =>
        r == ConnectivityResult.mobile ||
        r == ConnectivityResult.wifi ||
        r == ConnectivityResult.ethernet);
  } catch (_) {
    yield true;
  }

  // Listen to connectivity updates
  yield* connectivity.onConnectivityChanged.map((results) => results.any((r) =>
      r == ConnectivityResult.mobile ||
      r == ConnectivityResult.wifi ||
      r == ConnectivityResult.ethernet));
});
