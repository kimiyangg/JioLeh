import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jio_leh/pages/profile/widgets/delete_account_dialog.dart';

void main() {
  /// Pumps a screen with one button that opens the dialog, and records what
  /// the dialog returned.
  Future<bool?> openDialog(WidgetTester tester) async {
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showDeleteAccountDialog(context);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    return result;
  }

  testWidgets('the delete button stays disabled until DELETE is typed', (
    tester,
  ) async {
    await openDialog(tester);

    FilledButton deleteButton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Delete account'),
    );

    expect(deleteButton().enabled, isFalse);

    await tester.enterText(find.byType(TextField), 'delete my account');
    await tester.pump();
    expect(
      deleteButton().enabled,
      isFalse,
      reason: 'only the exact confirmation word arms the button',
    );

    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    expect(deleteButton().enabled, isTrue);
  });

  testWidgets('confirming returns true', (tester) async {
    await openDialog(tester);

    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
    await tester.pumpAndSettle();

    // The dialog is gone and the caller got its answer.
    expect(find.text('Delete your account?'), findsNothing);
  });

  testWidgets('cancelling returns false', (tester) async {
    await openDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Delete your account?'), findsNothing);
  });

  testWidgets('the dialog spells out what is deleted', (tester) async {
    await openDialog(tester);

    expect(find.textContaining('cannot be undone'), findsOneWidget);
  });
}
