import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:jio_leh/models/place.dart';
import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/models/user_pin.dart';
import 'package:jio_leh/services/moderation_service.dart';
import 'package:jio_leh/pages/map/shared_place_details_page_model.dart';

import '../../services/fakes/fake_account_service.dart';
import '../../services/fakes/fake_auth_service.dart';
import '../../services/fakes/fake_moderation_service.dart';
import '../../services/fakes/fake_pin_service.dart';

final _me = User(
  id: 'current-user',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-01-01T00:00:00.000Z',
);

UserPin _pin(
  String userId, {
  String? id,
  int? rating,
  List<String> tags = const [],
  String? sentimentLabel,
  double? sentimentScore,
}) => UserPin(
  id: id,
  userId: userId,
  emoji: '🍽️',
  rating: rating,
  aiTags: tags,
  sentimentLabel: sentimentLabel,
  sentimentScore: sentimentScore,
);

Place _place(List<UserPin> pins) =>
    Place(name: 'Test Place', latitude: 1.3, longitude: 103.8, pins: pins);

SharedPlaceDetailsPageModel _buildModel(
  Place place, {
  List<String> photoUrls = const [],
  FakeModerationService? moderation,
  FakePinService? pins,
  bool signedIn = false,
}) {
  return SharedPlaceDetailsPageModel(
    place: place,
    account: FakeAccountService(),
    pins: pins ?? FakePinService(photoUrls: photoUrls),
    auth: signedIn
        ? FakeAuthService(user: _me, signedIn: true)
        : FakeAuthService(),
    moderation: moderation ?? FakeModerationService(),
  );
}

void main() {
  group('averageRating', () {
    test('averages all rated pins', () async {
      final model = _buildModel(
        _place([
          _pin('a', rating: 5),
          _pin('b', rating: 4),
          _pin('c', rating: 4),
        ]),
      );
      await model.load();

      expect(model.averageRating, closeTo(4.33, 0.01));
      expect(model.ratingCount, 3);
    });

    test('skips unrated pins', () async {
      final model = _buildModel(_place([_pin('a', rating: 5), _pin('b')]));
      await model.load();

      expect(model.averageRating, 5.0);
      expect(model.ratingCount, 1);
    });

    test('is null when no pin has a rating', () async {
      final model = _buildModel(_place([_pin('a'), _pin('b')]));
      await model.load();

      expect(model.averageRating, null);
      expect(model.ratingCount, 0);
    });

    test('single pin with rating 0 averages to 0', () async {
      final model = _buildModel(_place([_pin('a', rating: 0)]));
      await model.load();

      expect(model.averageRating, 0.0);
      expect(model.ratingCount, 1);
    });
  });

  group('allPhotoUrls', () {
    test('merges photos from every entry', () async {
      final model = _buildModel(
        _place([_pin('a'), _pin('b')]),
        photoUrls: ['u1', 'u2'],
      );
      await model.load();

      expect(model.allPhotoUrls, ['u1', 'u2', 'u1', 'u2']);
    });

    test('is empty when no entry has photos', () async {
      final model = _buildModel(_place([_pin('a'), _pin('b')]));
      await model.load();

      expect(model.allPhotoUrls, isEmpty);
    });

    test('with a single entry returns just its photos', () async {
      final model = _buildModel(
        _place([_pin('a')]),
        photoUrls: ['u1', 'u2', 'u3'],
      );
      await model.load();

      expect(model.allPhotoUrls, ['u1', 'u2', 'u3']);
    });
  });

  group('allTags', () {
    test('deduplicates across friends preserving first-seen order', () async {
      final model = _buildModel(
        _place([
          _pin('a', tags: ['food', 'noodle']),
          _pin('b', tags: ['noodle', 'soup']),
        ]),
      );
      await model.load();

      expect(model.allTags, ['food', 'noodle', 'soup']);
    });

    test('is empty when no pin has tags', () async {
      final model = _buildModel(_place([_pin('a'), _pin('b')]));
      await model.load();

      expect(model.allTags, isEmpty);
    });
  });

  group('positivePercent', () {
    test('is null when no reviews are classified', () async {
      final model = _buildModel(_place([_pin('a'), _pin('b')]));
      await model.load();

      expect(model.positivePercent, isNull);
      expect(model.sentimentReviewCount, 0);
    });

    test(
      'is 100 when only one review is classified and it is positive',
      () async {
        final model = _buildModel(
          _place([
            _pin('a', sentimentLabel: 'POSITIVE', sentimentScore: 0.9),
            _pin('b'),
          ]),
        );
        await model.load();

        expect(model.positivePercent, 100);
        expect(model.sentimentReviewCount, 1);
      },
    );

    test(
      'is 100 when exactly two classified reviews are both positive',
      () async {
        final model = _buildModel(
          _place([
            _pin('a', sentimentLabel: 'POSITIVE', sentimentScore: 0.9),
            _pin('b', sentimentLabel: 'POSITIVE', sentimentScore: 0.8),
          ]),
        );
        await model.load();

        expect(model.positivePercent, 100);
        expect(model.sentimentReviewCount, 2);
      },
    );

    test('excludes mixed and unclassified reviews', () async {
      final model = _buildModel(
        _place([
          _pin('a', sentimentLabel: 'POSITIVE', sentimentScore: 0.9),
          _pin('b', sentimentLabel: 'POSITIVE', sentimentScore: 0.8),
          _pin('c', sentimentLabel: 'NEGATIVE', sentimentScore: 0.5),
          _pin('d'),
        ]),
      );
      await model.load();

      expect(model.positivePercent, 100);
      expect(model.sentimentReviewCount, 2);
    });

    test('rounds two-thirds positive to 67', () async {
      final model = _buildModel(
        _place([
          _pin('a', sentimentLabel: 'POSITIVE', sentimentScore: 0.9),
          _pin('b', sentimentLabel: 'POSITIVE', sentimentScore: 0.8),
          _pin('c', sentimentLabel: 'NEGATIVE', sentimentScore: 0.9),
        ]),
      );
      await model.load();

      expect(model.positivePercent, 67);
    });

    test('is 0 when all classified reviews are negative', () async {
      final model = _buildModel(
        _place([
          _pin('a', sentimentLabel: 'NEGATIVE', sentimentScore: 0.9),
          _pin('b', sentimentLabel: 'NEGATIVE', sentimentScore: 0.8),
        ]),
      );
      await model.load();

      expect(model.positivePercent, 0);
    });
  });

  group('moderation', () {
    test(
      'reporting a review files it and hides it from the reporter',
      () async {
        final moderation = FakeModerationService();
        final model = _buildModel(
          _place([_pin('a', id: 'pin-a'), _pin('b', id: 'pin-b')]),
          moderation: moderation,
        );
        await model.load();

        final result = await model.reportPin(
          entry: model.entries.first,
          reason: ReportReason.hateSpeech,
          details: 'Slurs in the review.',
        );

        expect(result, ModerationActionResult.done);
        expect(moderation.reports.single.contentId, 'pin-a');
        expect(
          moderation.reports.single.contentType,
          ReportedContentType.pinReview,
        );
        expect(model.entries.map((entry) => entry.pin.id), ['pin-b']);
      },
    );

    test('a repeat report still hides the review', () async {
      final moderation = FakeModerationService(throwAlreadyReported: true);
      final model = _buildModel(
        _place([_pin('a', id: 'pin-a')]),
        moderation: moderation,
      );
      await model.load();

      final result = await model.reportPin(
        entry: model.entries.first,
        reason: ReportReason.spam,
      );

      expect(result, ModerationActionResult.alreadyReported);
      expect(model.entries, isEmpty);
    });

    test('blocking an author drops every review they wrote here', () async {
      final moderation = FakeModerationService();
      final model = _buildModel(
        _place([
          _pin('a', id: 'pin-a1'),
          _pin('a', id: 'pin-a2'),
          _pin('b', id: 'pin-b'),
        ]),
        moderation: moderation,
      );
      await model.load();

      final result = await model.blockAuthor(model.entries.first);

      expect(result, ModerationActionResult.done);
      expect(moderation.blockedIds, ['a']);
      expect(model.entries.map((entry) => entry.pin.id), ['pin-b']);
    });

    test('a blocked author\'s reviews never load', () async {
      final moderation = FakeModerationService()..blockedIds.add('b');
      final model = _buildModel(
        _place([_pin('a', id: 'pin-a'), _pin('b', id: 'pin-b')]),
        moderation: moderation,
      );

      await model.load();

      expect(model.entries.map((entry) => entry.pin.id), ['pin-a']);
    });

    test('an already-reported review never loads', () async {
      final moderation = FakeModerationService();
      await moderation.reportContent(
        contentType: ReportedContentType.pinReview,
        contentId: 'pin-b',
        reason: ReportReason.other,
      );
      final model = _buildModel(
        _place([_pin('a', id: 'pin-a'), _pin('b', id: 'pin-b')]),
        moderation: moderation,
      );

      await model.load();

      expect(model.entries.map((entry) => entry.pin.id), ['pin-a']);
    });

    test('deleting your own review removes the pin', () async {
      final pins = FakePinService();
      final model = _buildModel(
        _place([_pin('current-user', id: 'pin-mine')]),
        pins: pins,
        signedIn: true,
      );
      await model.load();

      final entry = model.entries.single;
      expect(entry.isCurrentUser, isTrue);

      expect(await model.deleteOwnPin(entry), isTrue);
      expect(pins.deletedPinIds, ['pin-mine']);
      expect(model.entries, isEmpty);
    });
  });
}
