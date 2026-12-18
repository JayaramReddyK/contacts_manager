
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/connectivity_sync_service.dart';
import '../../data/datasources/contact_remote_data_source.dart';
import '../../data/repositories/contact_repository_impl.dart';
import '../../data/services/contact_sync_service.dart';
import '../../domain/repositories/contact_repository.dart';
import '../../../../core/network/dio_client.dart';

// 1. Create Dio client.
final dioProvider = Provider((ref) {
  return DioClient.create();
});

// 2. Create remote data source.
final contactRemoteDataSourceProvider =
Provider<ContactRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);

  return ContactRemoteDataSource(dio: dio);
});

// 3. Create repository.
final contactRepositoryProvider =
Provider<ContactRepository>((ref) {
  final remoteDataSource =
  ref.watch(contactRemoteDataSourceProvider);

  return ContactRepositoryImpl(
    remoteDataSource: remoteDataSource,
  );
});

// 4. Observe contacts stored in Hive.
final contactsStreamProvider =
StreamProvider((ref) {
  final repository = ref.watch(contactRepositoryProvider);

  return repository.watchContacts();
});

// 5. Refresh contacts from API.
final refreshContactsProvider = FutureProvider.family<bool, int>(
      (ref, page) async {
    final repository = ref.read(contactRepositoryProvider);

    return repository.refreshContacts(
      limit: 10,
      skip: page * 10,
    );
  },
);

final contactSyncServiceProvider =
Provider<ContactSyncService>((ref) {
  final remoteDataSource =
  ref.watch(contactRemoteDataSourceProvider);

  return ContactSyncService(
    remoteDataSource: remoteDataSource,
  );
});

final connectivitySyncServiceProvider =
Provider<ConnectivitySyncService>((ref) {
  final syncService = ref.watch(contactSyncServiceProvider);

  final service = ConnectivitySyncService(
    syncService: syncService,
    connectivity: Connectivity(),
  );

  ref.onDispose(() {
    service.dispose();
  });

  service.start();

  return service;
});
