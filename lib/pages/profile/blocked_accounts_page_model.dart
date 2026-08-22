import 'package:flutter/foundation.dart';

import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/services/moderation_service.dart';

/// Presentation state for [BlockedAccountsPage]: the list of accounts the user
/// has blocked, and unblocking them again.
class BlockedAccountsPageModel extends ChangeNotifier {
  BlockedAccountsPageModel({required this.moderation});

  final ModerationService moderation;

  List<UserProfile> _blocked = const [];
  bool _isLoading = true;
  String? _error;
  bool _disposed = false;

  List<UserProfile> get blocked => _blocked;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final blocked = await moderation.loadBlockedUsers();
      if (_disposed) return;
      _blocked = blocked;
      _isLoading = false;
    } catch (e, st) {
      if (_disposed) return;
      debugPrint('BlockedAccountsPageModel.load: $e\n$st');
      _isLoading = false;
      _error = 'Could not load your blocked accounts.';
    }

    notifyListeners();
  }

  /// Unblocks [profile] and returns whether it worked. The row is dropped from
  /// the list straight away so the screen matches what the user just did.
  Future<bool> unblock(UserProfile profile) async {
    try {
      await moderation.unblockUser(profile.id);
      if (_disposed) return true;

      _blocked = _blocked.where((other) => other.id != profile.id).toList();
      notifyListeners();
      return true;
    } catch (e, st) {
      debugPrint('BlockedAccountsPageModel.unblock: $e\n$st');
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
