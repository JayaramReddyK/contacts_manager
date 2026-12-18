
import 'package:flutter/material.dart';
import '../datasources/contact_remote_data_source.dart';
import '../models/contact_model.dart';
import '../../domain/entities/contact.dart';
import '../../domain/repositories/contact_repository.dart';
import '../../../../core/database/hive_database.dart';
import 'package:uuid/uuid.dart';
class ContactRepositoryImpl implements ContactRepository {
  final ContactRemoteDataSource remoteDataSource;

  ContactRepositoryImpl({
    required this.remoteDataSource,
  });

  // 1. Observe contacts stored in Hive.
  @override
  Stream<List<Contact>> watchContacts() {
    return HiveDatabase.watchContacts().map(
          (models) => models.map(_modelToEntity).toList(),
    );
  }

  // 2. Fetch contacts from API and save them locally.

  @override
  Future<bool> refreshContacts({
    int limit = 10,
    int skip = 0,
  }) async {
    debugPrint('START API REQUEST: skip=$skip');
    try {
      final page = await remoteDataSource.getContacts(
        limit: limit,
        skip: skip,
      );
      await HiveDatabase.saveRemoteTotal(page.total);
      debugPrint(
        'API SUCCESS: skip=${page.skip}, '
            'received=${page.contacts.length}, '
            'total=${page.total}',
      );
      for (final remoteContact in page.contacts) {
        final existing = HiveDatabase.getContact(
          remoteContact.localId,
        );

        if (existing != null &&
            (existing.syncStatus != 'synced' ||
                existing.isDeleted)) {
          continue;
        }

        await HiveDatabase.saveContact(remoteContact);
      }

      return page.skip + page.contacts.length < page.total;

    } catch (e) {
      debugPrint('API FAILED: skip=$skip, error=$e');
     return false;
    }
  }

  // 3. Search contacts.

  @override
  Future<List<Contact>> searchContacts(String query) async {
    final normalizedQuery = query.trim().toLowerCase();

    if (normalizedQuery.isEmpty) {
      return HiveDatabase.getAllContacts()
          .map(_modelToEntity)
          .toList();
    }

    // Always search locally first.
    final localContacts = HiveDatabase.getAllContacts();

    final localMatches = localContacts.where((contact) {
      return contact.fullName.toLowerCase().contains(normalizedQuery) ||
          contact.email.toLowerCase().contains(normalizedQuery) ||
          contact.phone.toLowerCase().contains(normalizedQuery);
    }).toList();

    try {
      // Also search the remote API.
      final page = await remoteDataSource.searchContacts(
        query: query.trim(),
      );

      // Save remote results in Hive.
      for (final remoteContact in page.contacts) {
        final existing = HiveDatabase.getContact(
          remoteContact.localId,
        );

        if (existing != null &&
            (existing.syncStatus != 'synced' || existing.isDeleted)) {
          continue;
        }

        await HiveDatabase.saveContact(remoteContact);
      }

      // Combine local and remote results without duplicates.
      final Map<String, Contact> combinedResults = {};

      for (final contact in page.contacts) {
        final model = HiveDatabase.getContact(contact.localId);

        if (model != null && !model.isDeleted) {
          combinedResults[model.localId] = _modelToEntity(model);
        } else {
          combinedResults[contact.localId] = _modelToEntity(contact);
        }
      }

      for (final contact in localMatches) {
        combinedResults[contact.localId] = _modelToEntity(contact);
      }

      return combinedResults.values.toList();
    } catch (e) {
      // If the API fails, return local matching contacts.
      return localMatches.map(_modelToEntity).toList();
    }
  }

  @override
  bool hasAllRemoteContactsCached() {
    final cachedCount =
    HiveDatabase.getCachedRemoteContactCount();

    final remoteTotal = HiveDatabase.getRemoteTotal();

    return remoteTotal > 0 && cachedCount >= remoteTotal;
  }

  @override
  Future<void> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    final contact = ContactModel(
      localId: const Uuid().v4(),
      remoteId: null,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      image: null,
      syncStatus: 'pending_create',
      isDeleted: false,
      updatedAt: DateTime.now().toIso8601String(),
    );

    // Save contact locally.
    await HiveDatabase.saveContact(contact);

    // Add create operation to sync queue.
    await HiveDatabase.enqueueSyncOperation(
      localId: contact.localId,
      operation: 'create',
    );
  }

  @override
  Future<void> updateContact({
    required String localId,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    final existingContact = HiveDatabase.getContact(localId);

    if (existingContact == null) {
      throw Exception('Contact not found.');
    }

    if (existingContact.isDeleted) {
      throw Exception('Cannot update a deleted contact.');
    }

    final nextSyncStatus =
    existingContact.remoteId == null
        ? 'pending_create'
        : 'pending_update';

    final updatedContact = existingContact.copyWith(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      syncStatus: nextSyncStatus,
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(updatedContact);

    await HiveDatabase.enqueueSyncOperation(
      localId: localId,
      operation: nextSyncStatus == 'pending_create'
          ? 'create'
          : 'update',
    );
  }

  @override
  Future<void> deleteContact(String localId) async {
    final existingContact = HiveDatabase.getContact(localId);

    if (existingContact == null) {
      throw Exception('Contact not found.');
    }

    // Contact was never uploaded.
    if (existingContact.remoteId == null) {
      await HiveDatabase.deleteContact(localId);

      // Remove any pending create/update operation.
      await HiveDatabase.removeSyncOperation(localId);

      return;
    }

    final deletedContact = existingContact.copyWith(
      isDeleted: true,
      syncStatus: 'pending_delete',
      updatedAt: DateTime.now().toIso8601String(),
    );

    await HiveDatabase.saveContact(deletedContact);

    await HiveDatabase.enqueueSyncOperation(
      localId: localId,
      operation: 'delete',
    );
  }


  // Convert database model into domain entity.
  Contact _modelToEntity(ContactModel model) {
    return Contact(
      localId: model.localId,
      remoteId: model.remoteId,
      firstName: model.firstName,
      lastName: model.lastName,
      email: model.email,
      phone: model.phone,
      image: model.image,
      syncStatus: model.syncStatus,
      isDeleted: model.isDeleted,
      updatedAt: model.updatedAt,
    );
  }
}
