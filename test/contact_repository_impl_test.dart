
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:contacts_manager/core/database/hive_database.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_data_source.dart';
import 'package:contacts_manager/features/contacts/data/repositories/contact_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class MockContactRemoteDataSource extends Mock
    implements ContactRemoteDataSource {}

void main() {
  late Directory tempDirectory;
  late MockContactRemoteDataSource mockRemoteDataSource;
  late ContactRepositoryImpl repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp();

    await HiveDatabase.initForTesting(tempDirectory.path);

    mockRemoteDataSource = MockContactRemoteDataSource();

    repository = ContactRepositoryImpl(
      remoteDataSource: mockRemoteDataSource,
    );
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('creates a contact and saves it locally', () async {
    await repository.createContact(
      firstName: 'John',
      lastName: 'Doe',
      email: 'john@example.com',
      phone: '9876543210',
    );

    final contacts = HiveDatabase.getAllContacts();

    expect(contacts.length, 1);
    expect(contacts.first.firstName, 'John');
    expect(contacts.first.lastName, 'Doe');
    expect(contacts.first.email, 'john@example.com');
    expect(contacts.first.phone, '9876543210');
    expect(contacts.first.remoteId, isNull);
    expect(contacts.first.syncStatus, 'pending_create');

    final pendingOperations =
    HiveDatabase.getPendingSyncOperations();

    expect(pendingOperations.length, 1);
    expect(pendingOperations.first['operation'], 'create');
  });



  test('updates an existing contact', () async {
    // First create a contact.
    await repository.createContact(
      firstName: 'John',
      lastName: 'Doe',
      email: 'john@example.com',
      phone: '9876543210',
    );

    final contact = HiveDatabase.getAllContacts().first;

    // Update the contact.
    await repository.updateContact(
      localId: contact.localId,
      firstName: 'Jane',
      lastName: 'Doe',
      email: 'jane@example.com',
      phone: '9999999999',
    );

    final updatedContact =
    HiveDatabase.getContact(contact.localId);

    expect(updatedContact, isNotNull);
    expect(updatedContact!.firstName, 'Jane');
    expect(updatedContact.lastName, 'Doe');
    expect(updatedContact.email, 'jane@example.com');
    expect(updatedContact.phone, '9999999999');
    expect(updatedContact.syncStatus, 'pending_create');

    // Updating a newly created contact should keep
    // its original create operation in the queue.
    final operations =
    HiveDatabase.getPendingSyncOperations();

    expect(operations.length, 1);
    expect(operations.first['operation'], 'create');
  });

  test('deletes a locally created contact', () async {
    // Create a contact.
    await repository.createContact(
      firstName: 'John',
      lastName: 'Doe',
      email: 'john@example.com',
      phone: '9876543210',
    );

    final contact = HiveDatabase.getAllContacts().first;

    // Delete the contact.
    await repository.deleteContact(contact.localId);

    // Verify permanent deletion.
    expect(
      HiveDatabase.getContact(contact.localId),
      isNull,
    );

    expect(HiveDatabase.getAllContacts(), isEmpty);

    // A create followed by delete should leave no
    // pending sync operation.
    expect(
      HiveDatabase.getPendingSyncOperations(),
      isEmpty,
    );
  });

  test('keeps cached contacts when API refresh fails', () async {
    // Arrange: Save an existing contact locally.
    final cachedContact = ContactModel(
      localId: 'local-1',
      remoteId: 1,
      firstName: 'John',
      lastName: 'Doe',
      email: 'john@example.com',
      phone: '9876543210',
      image: null,
      syncStatus: 'synced',
      isDeleted: false,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(cachedContact);

    // Simulate an API failure.
    when(
          () => mockRemoteDataSource.getContacts(
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/users'),
        type: DioExceptionType.connectionError,
        message: 'No internet connection',
      ),
    );

    // Act: Attempt to refresh.
    final result = await repository.refreshContacts();

    // Assert: Refresh fails gracefully.
    expect(result, false);

    // Existing local data must remain available.
    final contacts = HiveDatabase.getAllContacts();

    expect(contacts.length, 1);
    expect(contacts.first.firstName, 'John');
    expect(contacts.first.email, 'john@example.com');
  });

}
