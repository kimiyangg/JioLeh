import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/widgets/report_content_sheet.dart';

void main() {
  /// Opens the sheet and hands back a holder the test can read after it closes.
  Future<List<ReportSubmission?>> openSheet(
    WidgetTester tester, {
    ReportedContentType contentType = ReportedContentType.pinReview,
  }) async {
    final results = <ReportSubmission?>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                results.add(
                  await showReportContentSheet(
                    context: context,
                    contentType: contentType,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    return results;
  }

  testWidgets('the sheet names the kind of content being reported', (
    tester,
  ) async {
    await openSheet(tester, contentType: ReportedContentType.chatMessage);

    expect(find.text('Report this message'), findsOneWidget);
  });

  testWidgets('submit is disabled until a reason is picked', (tester) async {
    await openSheet(tester);

    // Tapping submit without a reason must not close the sheet.
    await tester.ensureVisible(find.text('Submit report'));
    await tester.tap(find.text('Submit report'));
    await tester.pumpAndSettle();
    expect(find.text('Report this review'), findsOneWidget);
  });

  testWidgets('picking a reason and submitting returns it', (tester) async {
    final results = await openSheet(tester);

    await tester.tap(find.text('Harassment or bullying'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'They keep targeting me.');
    await tester.ensureVisible(find.text('Submit report'));
    await tester.tap(find.text('Submit report'));
    await tester.pumpAndSettle();

    final submission = results.single;
    expect(submission, isNotNull);
    expect(submission!.reason, ReportReason.harassment);
    expect(submission.details, 'They keep targeting me.');
  });

  testWidgets('cancelling returns nothing', (tester) async {
    final results = await openSheet(tester);

    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(results.single, isNull);
  });
}
