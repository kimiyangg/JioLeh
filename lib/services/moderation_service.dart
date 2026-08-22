import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/models/user_profile.dart';

/// The contract for reporting and blocking. The whole app depends on this, so
/// the real Supabase service can be swapped for a fake in tests.
/// Write a sibling class if a new backend is needed in the future.
abstract class ModerationService {
  /// Files a report about one piece of content.
  ///
  /// [contentOwnerId] is the user who posted it, when the caller knows it; it
  /// lets a moderator see a pattern across one account. Throws
  /// [AlreadyReported] when this user has already reported this content.
  Future<void> reportContent({
    required ReportedContentType contentType,
    required String contentId,
    String? contentOwnerId,
    required ReportReason reason,
    String? details,
  });

  /// Loads every report the current user has filed. The app hides reported
  /// content from the person who reported it, so this is fetched once per
  /// session and kept in memory.
  Future<List<ContentReport>> loadMyReports();

  /// Blocks [userId]: neither account sees the other's content afterwards.
  Future<void> blockUser(String userId);

  /// Lifts a block on [userId]. Does nothing if they were not blocked.
  Future<void> unblockUser(String userId);

  /// The ids of every user the current user has blocked.
  Future<Set<String>> loadBlockedUserIds();

  /// The profiles of every user the current user has blocked, for the
  /// "Blocked accounts" screen where they can be unblocked again.
  Future<List<UserProfile>> loadBlockedUsers();
}

/// How a report or block attempt ended, for pages to turn into a message.
/// Reporting the same thing twice is [alreadyReported] rather than a failure:
/// nothing went wrong, the report was already on file.
enum ModerationActionResult { done, alreadyReported, failure }

/// Base class for all moderation-related exceptions.
class ModerationException implements Exception {
  final String message;
  const ModerationException(this.message);
  @override
  String toString() => message;
}

/// Exception thrown when the user has already reported this content.
class AlreadyReported extends ModerationException {
  const AlreadyReported() : super('You have already reported this.');
}
