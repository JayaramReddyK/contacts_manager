import '../datasources/contact_remote_data_source.dart';
import '../../../../core/database/hive_database.dart';
import 'package:flutter/foundation.dart';
class ContactSyncService {
  final ContactRemoteDataSource remoteDataSource;

  ContactSyncService({
    required this.remoteDataSource,
  });

  bool _isSyncing = false;

  Future<void> syncPendingOperations() async {
    // Prevent multiple sync processes running together.
    if (_isSyncing) return;

    _isSyncing = true;

    try {
      final operations =
      HiveDatabase.getPendingSyncOperations();

      debugPrint('SYNC WORKER STARTED');
      debugPrint('PENDING OPERATIONS: ${operations.length}');

      for (final operation in operations) {
        final localId = operation['localId'] as String;
        final operationType = operation['operation'] as String;

        final contact = HiveDatabase.getContact(localId);

        if (contact == null) {
          await HiveDatabase.removeSyncOperation(localId);
          continue;
        }
        debugPrint('PROCESSING: $operationType for $localId');
        try {
          switch (operationType) {
            case 'create':
              final response = await remoteDataSource.addContact(
                firstName: contact.firstName,
                lastName: contact.lastName,
                email: contact.email,
                phone: contact.phone,
              );

              final remoteId = response['id'] as int;

              final syncedContact = contact.copyWith(
                remoteId: remoteId,
                syncStatus: 'synced',
              );

              await HiveDatabase.saveContact(syncedContact);

              break;

            case 'update':
              if (contact.remoteId == null) {
                throw Exception('Remote ID is missing.');
              }

              await remoteDataSource.updateRemoteContact(
                remoteId: contact.remoteId!,
                firstName: contact.firstName,
                lastName: contact.lastName,
                email: contact.email,
                phone: contact.phone,
              );

              await HiveDatabase.saveContact(
                contact.copyWith(
                  syncStatus: 'synced',
                ),
              );

              break;

            case 'delete':
              if (contact.remoteId == null) {
                await HiveDatabase.deleteContact(localId);
              } else {
                await remoteDataSource.deleteRemoteContact(
                  contact.remoteId!,
                );

                await HiveDatabase.deleteContact(localId);
              }

              break;

            default:
              throw Exception(
                'Unknown sync operation: $operationType',
              );
          }
          debugPrint('SYNC SUCCESS: $operationType for $localId');
          // Remove the operation after successful processing.
          await HiveDatabase.removeSyncOperation(localId);
        } catch (e) {

          debugPrint('SYNC FAILED: $localId - $e');
          // Keep failed operations for a future retry.
          await HiveDatabase.incrementSyncAttempts(localId);
        }
      }
    } finally {
      debugPrint('SYNC WORKER FINISHED');
      _isSyncing = false;
    }
  }


}