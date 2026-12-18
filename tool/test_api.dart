import 'dart:io';
import 'package:contacts_manager/core/network/dio_client.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_data_source.dart';

Future<void> main() async {
  final dio = DioClient.create();

  final remoteDataSource = ContactRemoteDataSource(
    dio: dio,
  );

  try {
    // Fetch the first page.
    final page = await remoteDataSource.getContacts(
      limit: 10,
      skip: 0,
    );

    stdout.writeln('API connection successful!');
    stdout.writeln('Total contacts: ${page.total}');
    stdout.writeln('Contacts received: ${page.contacts.length}');

    for (final contact in page.contacts) {
      stdout.writeln('${contact.fullName} - ${contact.email}');
    }

    // Test search.
    final searchResult =
    await remoteDataSource.searchContacts(
      query: 'John',
    );

    stdout.writeln('\nSearch results for John:');

    for (final contact in searchResult.contacts) {
      stdout.writeln(contact.fullName);
    }
  } catch (e) {
    stdout.writeln('API test failed: $e');
  }
}
