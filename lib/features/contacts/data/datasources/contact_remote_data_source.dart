import 'package:dio/dio.dart';

import '../models/contact_model.dart';

class RemoteContactPage {
  final List<ContactModel> contacts;
  final int total;
  final int skip;
  final int limit;

  const RemoteContactPage({
    required this.contacts,
    required this.total,
    required this.skip,
    required this.limit,
  });
}

class ContactRemoteDataSource {
  final Dio dio;

  ContactRemoteDataSource({required this.dio});

  Future<RemoteContactPage> getContacts({
    int limit = 10,
    int skip = 0,
  }) async {
    try {
      final response = await dio.get(
        '/users',
        queryParameters: {
          'limit': limit,
          'skip': skip,
        },
      );

      return _parsePage(response.data);
    } on DioException catch (e) {
      throw Exception(
        'Failed to fetch contacts: ${e.message}',
      );
    }
  }

  Future<RemoteContactPage> searchContacts({
    required String query,
    int limit = 10,
    int skip = 0,
  }) async {
    try {
      final response = await dio.get(
        '/users/search',
        queryParameters: {
          'q': query,
          'limit': limit,
          'skip': skip,
        },
      );

      return _parsePage(response.data);
    } on DioException catch (e) {
      throw Exception(
        'Failed to search contacts: ${e.message}',
      );
    }
  }

  RemoteContactPage _parsePage(dynamic data) {
    final users = data['users'] as List<dynamic>;

    return RemoteContactPage(
      contacts: users
          .map(
            (user) => ContactModel.fromApiJson(
          user as Map<String, dynamic>,
        ),
      )
          .toList(),
      total: data['total'] as int,
      skip: data['skip'] as int,
      limit: data['limit'] as int,
    );
  }

  // Create a contact on the server.
  Future<Map<String, dynamic>> addContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    try {
      final response = await dio.post(
        '/users/add',
        data: {
          'firstName': firstName,
          'lastName': lastName,
          'email': email,
          'phone': phone,
        },
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to create contact: ${e.message}');
    }
  }

// Update an existing server contact.
  Future<Map<String, dynamic>> updateRemoteContact({
    required int remoteId,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    try {
      final response = await dio.put(
        '/users/$remoteId',
        data: {
          'firstName': firstName,
          'lastName': lastName,
          'email': email,
          'phone': phone,
        },
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to update contact: ${e.message}');
    }
  }

// Delete an existing server contact.
  Future<void> deleteRemoteContact(int remoteId) async {
    try {
      await dio.delete('/users/$remoteId');
    } on DioException catch (e) {
      throw Exception('Failed to delete contact: ${e.message}');
    }
  }
}
