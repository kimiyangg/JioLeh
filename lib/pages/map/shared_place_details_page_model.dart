import 'package:flutter/foundation.dart';

import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/models/place.dart';
import 'package:jio_leh/models/user_pin.dart';
import 'package:jio_leh/pages/map/models/friend_pin_entry.dart';
import 'package:jio_leh/services/account_service.dart';
import 'package:jio_leh/services/auth_service.dart';
import 'package:jio_leh/services/moderation_service.dart';
import 'package:jio_leh/services/pin_service.dart';

/// Presentation state and logic for [SharedPlaceDetailsSheet].
///
/// Resolves every friend's [UserPin] on [place] into a [FriendPinEntry] by
/// fetching their profile and signed photo URLs. Call [load] once after
/// construction. Mirrors the pattern in [InvitationsPageModel].
class SharedPlaceDetailsPageModel extends ChangeNotifier {
  SharedPlaceDetailsPageModel({
    required this.place,
    required this.account,
    required this.pins,
    required this.auth,
    required this.moderation,
  });

  final Place place;
  final AccountService account;
  final PinService pins;
  final AuthService auth;
  final ModerationService moderation;

  List<FriendPinEntry> _entries = const [];
  bool _isLoading = true;
  String? _error;
  bool _disposed = false;

  List<FriendPinEntry> get entries => _entries;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<String> get allPhotoUrls => [
    for (final entry in _entries) ...entry.photoUrls,
  ];

  List<String> get allTags {
    final seen = <String>{};
    return [
      for (final entry in _entries)
        for (final tag in entry.pin.aiTags)
          if (seen.add(tag)) tag,
    ];
  }

  int get ratingCount =>
      _entries.where((entry) => entry.pin.rating != null).length;

  double? get averageRating {
    final ratings = [
      for (final entry in _entries)
        if (entry.pin.rating != null) entry.pin.rating!,
    ];
    if (ratings.isEmpty) return null;
    return ratings.reduce((a, b) => a + b) / ratings.length;
  }

  List<PinSentiment> get _classifiedSentiments {
    final classified = <PinSentiment>[];
    for (final entry in _entries) {
      final sentiment = entry.pin.sentiment;
      if (sentiment != null && sentiment != PinSentiment.mixed) {
        classified.add(sentiment);
      }
    }
    return classified;
  }

  int get sentimentReviewCount => _classifiedSentiments.length;

  int? get positivePercent {
    final classified = _classifiedSentiments;
    if (classified.isEmpty) return null;
    final positive = classified
        .where((sentiment) => sentiment == PinSentiment.positive)
        .length;
    return (positive * 100 / classified.length).round();
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final currentUserId = auth.getCurrentUser()?.id;

      // Content the user has reported or whose author they blocked should be
      // gone for them straight away, without waiting for a moderator. The
      // server hides blocked users' pins too, but the place was loaded before
      // this block may have been made.
      final hidden = await _hiddenAuthorsAndPins();

      final visiblePins = place.pins.where((pin) {
        if (hidden.authorIds.contains(pin.userId)) return false;
        return pin.id == null || !hidden.pinIds.contains(pin.id);
      });

      final entries = await Future.wait(
        visiblePins.map((pin) async {
          final profile = await account.getProfileById(pin.userId);
          final photoUrls = await pins.createPhotoUrls(pin.photoPaths);
          return FriendPinEntry(
            pin: pin,
            profile: profile,
            photoUrls: photoUrls,
            isCurrentUser: pin.userId == currentUserId,
          );
        }),
      );

      if (_disposed) return;
      _entries = entries;
      _isLoading = false;
    } catch (e, st) {
      if (_disposed) return;
      debugPrint('SharedPlaceDetailsPageModel.load: $e\n$st');
      _isLoading = false;
      _error = e.toString();
    }

    notifyListeners();
  }

  /// The authors and reviews this user should not be shown: everyone they have
  /// blocked, and every review they have already reported.
  ///
  /// Best-effort — if moderation data cannot be loaded, the place still opens
  /// rather than failing on a filter.
  Future<({Set<String> authorIds, Set<String> pinIds})>
  _hiddenAuthorsAndPins() async {
    try {
      final blocked = await moderation.loadBlockedUserIds();
      final reports = await moderation.loadMyReports();

      return (
        authorIds: blocked,
        pinIds: reports
            .where(
              (report) => report.contentType == ReportedContentType.pinReview,
            )
            .map((report) => report.contentId)
            .toSet(),
      );
    } catch (e, st) {
      debugPrint('SharedPlaceDetailsPageModel._hiddenAuthorsAndPins: $e\n$st');
      return (authorIds: <String>{}, pinIds: <String>{});
    }
  }

  /// Reports one review on this place, then hides it from the reporter.
  Future<ModerationActionResult> reportPin({
    required FriendPinEntry entry,
    required ReportReason reason,
    String? details,
  }) async {
    final pinId = entry.pin.id;
    if (pinId == null) return ModerationActionResult.failure;

    try {
      await moderation.reportContent(
        contentType: ReportedContentType.pinReview,
        contentId: pinId,
        contentOwnerId: entry.pin.userId,
        reason: reason,
        details: details,
      );
      _removeEntry(entry);
      return ModerationActionResult.done;
    } on AlreadyReported {
      _removeEntry(entry);
      return ModerationActionResult.alreadyReported;
    } catch (e, st) {
      debugPrint('SharedPlaceDetailsPageModel.reportPin: $e\n$st');
      return ModerationActionResult.failure;
    }
  }

  /// Blocks the author of [entry] and drops everything they wrote here.
  Future<ModerationActionResult> blockAuthor(FriendPinEntry entry) async {
    try {
      await moderation.blockUser(entry.pin.userId);

      if (!_disposed) {
        _entries = _entries
            .where((other) => other.pin.userId != entry.pin.userId)
            .toList();
        notifyListeners();
      }
      return ModerationActionResult.done;
    } catch (e, st) {
      debugPrint('SharedPlaceDetailsPageModel.blockAuthor: $e\n$st');
      return ModerationActionResult.failure;
    }
  }

  /// Deletes the user's own review of this place. Returns whether it worked.
  Future<bool> deleteOwnPin(FriendPinEntry entry) async {
    final pinId = entry.pin.id;
    if (pinId == null || !entry.isCurrentUser) return false;

    try {
      await pins.deleteOwnPin(pinId);
      _removeEntry(entry);
      return true;
    } catch (e, st) {
      debugPrint('SharedPlaceDetailsPageModel.deleteOwnPin: $e\n$st');
      return false;
    }
  }

  void _removeEntry(FriendPinEntry entry) {
    if (_disposed) return;
    _entries = _entries.where((other) => other.pin.id != entry.pin.id).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
