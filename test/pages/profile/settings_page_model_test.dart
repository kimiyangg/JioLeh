import 'package:flutter_test/flutter_test.dart';

import 'package:jio_leh/pages/profile/settings_page_model.dart';

import '../../services/fakes/fake_account_service.dart';
import '../../services/fakes/fake_auth_service.dart';

void main() {
  group('SettingsPageModel.deleteAccount', () {
    test('deletes the account and reports success', () async {
      final account = FakeAccountService(hasProfile: true);
      final model = SettingsPageModel(
        account: account,
        auth: FakeAuthService(),
      );

      expect(await model.deleteAccount(), isTrue);
      expect(account.deleteAccountCalls, 1);
      expect(model.error, isNull);
    });

    test('surfaces a failure without leaving the button stuck', () async {
      final account = FakeAccountService(hasProfile: true)
        ..deleteAccountError = StateError('server said no');
      final model = SettingsPageModel(
        account: account,
        auth: FakeAuthService(),
      );

      expect(await model.deleteAccount(), isFalse);
      expect(model.isDeleting, isFalse);
      expect(model.error, isNotNull);
    });

    test('a second tap while deleting is ignored', () async {
      final account = FakeAccountService(hasProfile: true);
      final model = SettingsPageModel(
        account: account,
        auth: FakeAuthService(),
      );

      final first = model.deleteAccount();
      final second = await model.deleteAccount();

      expect(second, isFalse, reason: 'the in-flight delete owns the request');
      expect(await first, isTrue);
      expect(account.deleteAccountCalls, 1);
    });
  });
}
