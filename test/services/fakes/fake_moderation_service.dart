import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/services/moderation_service.dart';

/// A pretend ModerationService for tests. No network — reports and blocks are
/// kept in memory so a test can assert what the user did.
class FakeModerationService extends ModerationService {
  FakeModerationService({
    this.throwAlreadyReported = false,
    List<UserProfile>? blockedProfiles,
  }) : blockedProfiles = blockedProfiles ?? [];

  /// Make [reportContent] fail the way a repeat report does.
  bool throwAlreadyReported;

  /// What [loadBlockedUsers] returns.
  List<UserProfile> blockedProfiles;

  /// Every report filed through this fake, oldest first.
  final List<ContentReport> reports = [];

  /// Ids passed to [blockUser], in call order.
  final List<String> blockedIds = [];

  /// Ids passed to [unblockUser], in call order.
  final List<String> unblockedIds = [];

  @override
  Future<void> reportContent({
    required ReportedContentType contentType,
    required String contentId,
    String? contentOwnerId,
    required ReportReason reason,
    String? details,
  }) async {
    if (throwAlreadyReported) throw const AlreadyReported();

    reports.add(
      ContentReport(
        id: 'report-${reports.length + 1}',
        contentType: contentType,
        contentId: contentId,
        reason: reason,
        details: details,
        createdAt: DateTime(2026, 1, 1),
      ),
    );
  }

  @override
  Future<List<ContentReport>> loadMyReports() async => List.of(reports);

  @override
  Future<void> blockUser(String userId) async {
    blockedIds.add(userId);
  }

  @override
  Future<void> unblockUser(String userId) async {
    unblockedIds.add(userId);
    blockedProfiles.removeWhere((profile) => profile.id == userId);
  }

  @override
  Future<Set<String>> loadBlockedUserIds() async {
    return {...blockedIds, ...blockedProfiles.map((profile) => profile.id)}
      ..removeAll(unblockedIds);
  }

  @override
  Future<List<UserProfile>> loadBlockedUsers() async =>
      List.of(blockedProfiles);
}
