import 'dart:async';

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
          syncService.syncPendingOperations();
        }
      },
    );

    final results = await connectivity.checkConnectivity();



    if (_hasConnection(results)) {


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