import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/material.dart';
import '../../features/contacts/data/models/contact_model.dart';

class HiveDatabase {
  // Box names
  static const String contactsBoxName = 'contacts';
  static const String syncQueueBoxName = 'sync_queue';

  // Database boxes
  static late Box<String> contactsBox;
  static late Box<String> syncQueueBox;

  // Initialize Hive
  static Future<void> init() async {
    await Hive.initFlutter();

    contactsBox = await Hive.openBox<String>(
      contactsBoxName,
    );

    syncQueueBox = await Hive.openBox<String>(
      syncQueueBoxName,
    );
  }

  // Initialize Hive using temporary storage during tests.
  static Future<void> initForTesting(String path) async {
    Hive.init(path);

    contactsBox = await Hive.openBox<String>(
      contactsBoxName,
    );

    syncQueueBox = await Hive.openBox<String>(
      syncQueueBoxName,
    );
  }
  // Save a contact
  static Future<void> saveContact(
      ContactModel contact,
      ) async {
    await contactsBox.put(
      contact.localId,
      contact.toJsonString(),
    );
  }

  // Get a contact using local ID
  static ContactModel? getContact(String localId) {
    final jsonString = contactsBox.get(localId);

    if (jsonString == null) {
      return null;
    }

    return ContactModel.fromJsonString(jsonString);
  }

  // Get all non-deleted contacts
  static List<ContactModel> getAllContacts() {
    return contactsBox.values
        .map(ContactModel.fromJsonString)
        .where((contact) => !contact.isDeleted)
        .toList();
  }

  // Delete a contact permanently
  static Future<void> deleteContact(String localId) async {
    await contactsBox.delete(localId);
  }

  // Observe database changes
  static Stream<List<ContactModel>> watchContacts() async* {
    yield getAllContacts();

    yield* contactsBox.watch().map(
          (_) => getAllContacts(),
    );
  }

  // Clear all contacts (useful for testing)
  static Future<void> clearContacts() async {
    await contactsBox.clear();
  }

  static void debugContactCount() {
    final allContacts = contactsBox.values
        .map(ContactModel.fromJsonString)
        .toList();

    final deletedCount =
        allContacts.where((contact) => contact.isDeleted).length;

    debugPrint('Total stored: ${allContacts.length}');
    debugPrint('Deleted: $deletedCount');
    debugPrint('Visible: ${getAllContacts().length}');
  }

  static Future<void> saveRemoteTotal(int total) async {
    await syncQueueBox.put('remote_total', total.toString());
  }

  static int getRemoteTotal() {
    return int.tryParse(
      syncQueueBox.get('remote_total') ?? '',
    ) ??
        0;
  }
  static int getCachedRemoteContactCount() {
    return contactsBox.values
        .map(ContactModel.fromJsonString)
        .where((contact) => contact.remoteId != null)
        .length;
  }
  static String _operationKey(String localId) {
    return 'operation_$localId';
  }

  static Future<void> enqueueSyncOperation({
    required String localId,
    required String operation,
  }) async {
    final key = _operationKey(localId);

    final existingJson = syncQueueBox.get(key);

    String finalOperation = operation;

    if (existingJson != null) {
      final existing = jsonDecode(existingJson) as Map<String, dynamic>;
      final previousOperation = existing['operation'] as String;

      // Creating and then editing still requires only a create.
      if (previousOperation == 'create' && operation == 'update') {
        finalOperation = 'create';
      }

      // Creating and then deleting means nothing needs uploading.
      if (previousOperation == 'create' && operation == 'delete') {
        await syncQueueBox.delete(key);
        return;
      }
    }

    final queueItem = {
      'localId': localId,
      'operation': finalOperation,
      'createdAt': DateTime.now().toIso8601String(),
      'attempts': 0,
    };

    await syncQueueBox.put(
      key,
      jsonEncode(queueItem),
    );
  }
  static List<Map<String, dynamic>> getPendingSyncOperations() {
    return syncQueueBox.keys
        .where((key) => key.toString().startsWith('operation_'))
        .map((key) {
      final jsonString = syncQueueBox.get(key);

      return jsonDecode(jsonString!) as Map<String, dynamic>;
    })
        .toList();
  }

  static Future<void> removeSyncOperation(String localId) async {
    await syncQueueBox.delete(_operationKey(localId));
  }

  static Future<void> incrementSyncAttempts(String localId) async {
    final key = _operationKey(localId);
    final jsonString = syncQueueBox.get(key);

    if (jsonString == null) return;

    final item = jsonDecode(jsonString) as Map<String, dynamic>;

    item['attempts'] = (item['attempts'] as int) + 1;

    await syncQueueBox.put(
      key,
      jsonEncode(item),
    );
  }
}
