
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:contacts_manager/features/contacts/domain/entities/contact.dart';
import 'package:contacts_manager/features/contacts/presentation/screens/contacts_screen.dart';

void main() {
  testWidgets('ContactTile displays contact information',
          (WidgetTester tester) async {
        final contact = Contact(
          localId: 'test-1',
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

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ContactTile(
                contact: contact,
                onTap: () {},
                onDelete: () {},
              ),
            ),
          ),
        );

        // Verify contact information is displayed.
        expect(find.text('John Doe'), findsOneWidget);
        expect(find.text('john@example.com'), findsOneWidget);
        expect(find.text('9876543210'), findsOneWidget);

        // Verify delete button exists.
        expect(find.byTooltip('Delete contact'), findsOneWidget);
      });
}
