import 'package:flutter_test/flutter_test.dart';

import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/pages/profile/blocked_accounts_page_model.dart';

import '../../services/fakes/fake_moderation_service.dart';

const _blocked = UserProfile(
  id: 'u2',
  username: 'rude_one',
  displayName: 'Rude One',
  birthday: null,
  bio: null,
  avatarUrl: null,
);

void main() {
  group('BlockedAccountsPageModel', () {
    test('loads the accounts the user has blocked', () async {
      final model = BlockedAccountsPageModel(
        moderation: FakeModerationService(blockedProfiles: [_blocked]),
      );

      await model.load();

      expect(model.isLoading, isFalse);
      expect(model.blocked.single.id, 'u2');
      expect(model.error, isNull);
    });

    test('unblocking drops the row from the list', () async {
      final moderation = FakeModerationService(blockedProfiles: [_blocked]);
      final model = BlockedAccountsPageModel(moderation: moderation);
      await model.load();

      expect(await model.unblock(_blocked), isTrue);

      expect(moderation.unblockedIds, ['u2']);
      expect(model.blocked, isEmpty);
    });
  });
}
