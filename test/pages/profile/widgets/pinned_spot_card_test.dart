import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jio_leh/models/place.dart';
import 'package:jio_leh/models/user_pin.dart';
import 'package:jio_leh/pages/profile/models/pinned_spot_entry.dart';
import 'package:jio_leh/pages/profile/widgets/pinned_spot_card.dart';

final _entry = PinnedSpotEntry(
  place: const Place(
    id: 'pl1',
    name: 'Marina Bay Sands Singapore',
    latitude: 1.2834,
    longitude: 103.8607,
    category: '🏨',
    pins: [],
  ),
  pin: const UserPin(id: 'pin1', userId: 'me', emoji: '🏨', rating: 5),
  thumbnailUrl: null,
);

/// Puts the card in a grid cell the same shape the app gives it. A widget test
/// fails on overflow, so these are the regression guards for the 1.7-pixel
/// overflow the fixed-height photo used to cause.
Widget _wrap({required double cellWidth, required double aspectRatio}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: cellWidth,
        height: cellWidth / aspectRatio,
        child: PinnedSpotCard(entry: _entry),
      ),
    ),
  );
}

void main() {
  testWidgets('fits the profile preview grid cell', (tester) async {
    // PinnedSpotsSection: 2 columns, childAspectRatio 1.1, on a 402pt-wide
    // phone with 20pt page padding and 16pt cross-axis spacing.
    await tester.pumpWidget(_wrap(cellWidth: 173, aspectRatio: 1.1));

    expect(find.text('Marina Bay Sands Singapore'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits the taller My Pinned Spots grid cell', (tester) async {
    // MyPinnedSpotsPage uses the same 2 columns at childAspectRatio 0.85.
    await tester.pumpWidget(_wrap(cellWidth: 173, aspectRatio: 0.85));

    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a short cell at a large text scale', (tester) async {
    // Accessibility text sizes grow the name and category lines, which is what
    // eats the space the photo used to claim outright.
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: _wrap(cellWidth: 173, aspectRatio: 1.1),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the delete affordance only when a callback is given', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(cellWidth: 173, aspectRatio: 1.1));
    expect(find.byIcon(Icons.delete_outline), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 173,
            height: 173 / 1.1,
            child: PinnedSpotCard(entry: _entry, onDelete: () {}),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
  });
}
