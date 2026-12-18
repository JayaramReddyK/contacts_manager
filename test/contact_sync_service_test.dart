
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

import 'package:contacts_manager/core/database/hive_database.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_model.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_data_source.dart';
import 'package:contacts_manager/features/contacts/data/services/contact_sync_service.dart';

class MockContactRemoteDataSource extends Mock
    implements ContactRemoteDataSource {}

void main() {
  late Directory tempDirectory;
  late MockContactRemoteDataSource mockRemoteDataSource;
  late ContactSyncService syncService;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp();

    await HiveDatabase.initForTesting(tempDirectory.path);

    mockRemoteDataSource = MockContactRemoteDataSource();

    syncService = ContactSyncService(
      remoteDataSource: mockRemoteDataSource,
    );
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('successfully syncs a newly created contact', () async {
    // Arrange: Save a pending contact locally.
    final contact = ContactModel(
      localId: 'local-1',
      remoteId: null,
      firstName: 'John',
      lastName: 'Doe',
      email: 'john@example.com',
      phone: '9876543210',
      image: null,
      syncStatus: 'pending_create',
      isDeleted: false,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(contact);

    await HiveDatabase.enqueueSyncOperation(
      localId: contact.localId,
      operation: 'create',
    );

    // Simulate successful server response.
    when(
          () => mockRemoteDataSource.addContact(
        firstName: 'John',
        lastName: 'Doe',
        email: 'john@example.com',
        phone: '9876543210',
      ),
    ).thenAnswer((_) async => {'id': 101});

    // Act.
    await syncService.syncPendingOperations();

    // Assert.
    final syncedContact =
    HiveDatabase.getContact('local-1');

    expect(syncedContact, isNotNull);
    expect(syncedContact!.remoteId, 101);
    expect(syncedContact.syncStatus, 'synced');

    expect(
      HiveDatabase.getPendingSyncOperations(),
      isEmpty,
    );
  });

  test('successfully syncs an updated contact', () async {
    final contact = ContactModel(
      localId: 'local-2',
      remoteId: 20,
      firstName: 'Jane',
      lastName: 'Doe',
      email: 'jane@example.com',
      phone: '9999999999',
      image: null,
      syncStatus: 'pending_update',
      isDeleted: false,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(contact);

    await HiveDatabase.enqueueSyncOperation(
      localId: contact.localId,
      operation: 'update',
    );

    when(
          () => mockRemoteDataSource.updateRemoteContact(
        remoteId: 20,
        firstName: 'Jane',
        lastName: 'Doe',
        email: 'jane@example.com',
        phone: '9999999999',
      ),
    ).thenAnswer((_) async => {});

    await syncService.syncPendingOperations();

    final syncedContact =
    HiveDatabase.getContact('local-2');

    expect(syncedContact, isNotNull);
    expect(syncedContact!.syncStatus, 'synced');

    expect(
      HiveDatabase.getPendingSyncOperations(),
      isEmpty,
    );
  });

  test('successfully syncs a deleted contact', () async {
    final contact = ContactModel(
      localId: 'local-3',
      remoteId: 30,
      firstName: 'Alex',
      lastName: 'Smith',
      email: 'alex@example.com',
      phone: '8888888888',
      image: null,
      syncStatus: 'pending_delete',
      isDeleted: true,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(contact);

    await HiveDatabase.enqueueSyncOperation(
      localId: contact.localId,
      operation: 'delete',
    );

    when(
          () => mockRemoteDataSource.deleteRemoteContact(30),
    ).thenAnswer((_) async {});

    await syncService.syncPendingOperations();

    expect(
      HiveDatabase.getContact('local-3'),
      isNull,
    );

    expect(
      HiveDatabase.getPendingSyncOperations(),
      isEmpty,
    );
  });

  test('keeps failed operations in queue for retry', () async {
    final contact = ContactModel(
      localId: 'local-4',
      remoteId: null,
      firstName: 'David',
      lastName: 'Smith',
      email: 'david@example.com',
      phone: '7777777777',
      image: null,
      syncStatus: 'pending_create',
      isDeleted: false,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(contact);

    await HiveDatabase.enqueueSyncOperation(
      localId: contact.localId,
      operation: 'create',
    );

    // Simulate server failure.
    when(
          () => mockRemoteDataSource.addContact(
        firstName: 'David',
        lastName: 'Smith',
        email: 'david@example.com',
        phone: '7777777777',
      ),
    ).thenThrow(Exception('Server unavailable'));

    await syncService.syncPendingOperations();

    // Failed operation should remain in queue.
    final operations =
    HiveDatabase.getPendingSyncOperations();

    expect(operations.length, 1);
    expect(operations.first['operation'], 'create');
    expect(operations.first['attempts'], 1);

    // Contact should remain pending.
    final savedContact =
    HiveDatabase.getContact('local-4');

    expect(savedContact, isNotNull);
    expect(savedContact!.syncStatus, 'pending_create');
  });
}
