
import 'package:contacts_manager/features/contacts/presentation/widget/contact_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:contacts_manager/features/contacts/domain/entities/contact.dart';


void main() {
  testWidgets('ContactCard displays contact information',
          (WidgetTester tester) async {
        final contact = Contact(
          localId: 'local-1',
          remoteId: 1,
          firstName: 'John',
          lastName: 'Doe',
          email: 'john@example.com',
          phone: '1234567890',
          image: null,
          syncStatus: 'synced',
          isDeleted: false,
          updatedAt: '2026-12-18T00:00:00.000',
        );

        var editTapped = false;
        var deleteTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ContactCard(
                contact: contact,
                onTap: () => editTapped = true,
                onDelete: () => deleteTapped = true,
              ),
            ),
          ),
        );

        expect(find.text('John Doe'), findsOneWidget);
        expect(find.text('john@example.com'), findsOneWidget);
        expect(find.text('1234567890'), findsOneWidget);

        await tester.tap(find.byTooltip('Edit contact'));
        expect(editTapped, isTrue);

        await tester.tap(find.byTooltip('Delete contact'));
        expect(deleteTapped, isTrue);
      });
}
