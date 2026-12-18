import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../features/contacts/data/services/contact_sync_service.dart';

class ConnectivitySyncService {
  final ContactSyncService syncService;
  final Connectivity connectivity;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  ConnectivitySyncService({
    required this.syncService,
    required this.connectivity,
  });

  Future<void> start() async {
    _subscription = connectivity.onConnectivityChanged.listen(
          (results) {
        if (_hasConnection(results)) {
          debugPrint('INTERNET AVAILABLE - Starting synchronization');

          syncService.syncPendingOperations();
        } else {
          debugPrint('INTERNET DISCONNECTED');
        }
      },
    );

    final results = await connectivity.checkConnectivity();

    debugPrint('INITIAL CONNECTIVITY: $results');

    if (_hasConnection(results)) {
      debugPrint('INITIAL SYNC STARTED');

      await syncService.syncPendingOperations();
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any(
          (result) => result != ConnectivityResult.none,
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}