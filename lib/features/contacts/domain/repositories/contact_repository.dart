
import '../entities/contact.dart';

abstract class ContactRepository {
  Stream<List<Contact>> watchContacts();

  Future<bool> refreshContacts({
    int limit = 10,
    int skip = 0,
  });

  Future<List<Contact>> searchContacts(String query);

  bool hasAllRemoteContactsCached();

  Future<void> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  });


  Future<void> updateContact({
    required String localId,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  });

  Future<void> deleteContact(String localId);
}
