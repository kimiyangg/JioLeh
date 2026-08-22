import 'package:flutter/foundation.dart';

import 'package:jio_leh/services/account_service.dart';
import 'package:jio_leh/services/auth_service.dart';

/// Presentation state and logic for [SettingsPage].
///
/// Owns the account-deletion call and its in-flight/error state. Navigation and
/// confirmation dialogs stay in the widget.
class SettingsPageModel extends ChangeNotifier {
  SettingsPageModel({required this.account, required this.auth});

  final AccountService account;
  final AuthService auth;

  bool _isDeleting = false;
  String? _error;
  bool _disposed = false;

  bool get isDeleting => _isDeleting;
  String? get error => _error;

  /// Deletes the account and returns whether it worked. The service signs the
  /// user out on success, so the caller only has to leave the screen.
  Future<bool> deleteAccount() async {
    if (_isDeleting) return false;

    _isDeleting = true;
    _error = null;
    notifyListeners();

    try {
      await account.deleteAccount();
      // No state update on success: the account is gone and the widget is on
      // its way out, so notifying a disposed model would be the only effect.
      return true;
    } catch (e, st) {
      debugPrint('SettingsPageModel.deleteAccount: $e\n$st');
      if (_disposed) return false;

      _isDeleting = false;
      _error = 'Could not delete your account. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() => auth.signOut();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
