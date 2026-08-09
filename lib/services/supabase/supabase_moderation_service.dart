import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/services/auth_service.dart';
import 'package:jio_leh/services/moderation_service.dart';

/// The real [ModerationService] used in production, backed by Supabase.
/// Write a sibling class if a new backend is needed in the future.
class SupabaseModerationService extends ModerationService {
  SupabaseModerationService({
    required SupabaseClient client,
    required this.auth,
  }) : _supabase = client;

  final AuthService auth;
  final SupabaseClient _supabase;

  static const _reportsTable = 'content_reports';
  static const _blocksTable = 'blocked_users';

  /// Postgres unique-violation code. `content_reports` is unique per
  /// (reporter, content), so this means "already reported".
  static const _duplicateCode = '23505';

  @override
  Future<void> reportContent({
    required ReportedContentType contentType,
    required String contentId,
    String? contentOwnerId,
    required ReportReason reason,
    String? details,
  }) async {
    final userId = auth.getCurrentUserId();
    final trimmedDetails = details?.trim();

    try {
      await _supabase.from(_reportsTable).insert({
        'reporter_id': userId,
        'content_type': contentType.dbValue,
        'content_id': contentId,
        'content_owner_id': contentOwnerId,
        'reason': reason.dbValue,
        if (trimmedDetails != null && trimmedDetails.isNotEmpty)
          'details': trimmedDetails,
      });
    } on PostgrestException catch (e) {
      if (e.code == _duplicateCode) {
        throw const AlreadyReported();
      }
      rethrow;
    }
  }

  @override
  Future<List<ContentReport>> loadMyReports() async {
    final userId = auth.getCurrentUserId();

    final rows = await _supabase
        .from(_reportsTable)
        .select()
        .eq('reporter_id', userId)
        .order('created_at', ascending: false);

    return rows
        .map((row) => ContentReport.fromMap(row))
        .toList(growable: false);
  }

  @override
  Future<void> blockUser(String userId) async {
    final blockerId = auth.getCurrentUserId();

    // Blocking twice is not an error from the user's point of view, so upsert
    // rather than surfacing the unique violation on the primary key.
    await _supabase.from(_blocksTable).upsert({
      'blocker_id': blockerId,
      'blocked_id': userId,
    }, onConflict: 'blocker_id,blocked_id');
  }

  @override
  Future<void> unblockUser(String userId) async {
    final blockerId = auth.getCurrentUserId();

    await _supabase
        .from(_blocksTable)
        .delete()
        .eq('blocker_id', blockerId)
        .eq('blocked_id', userId);
  }

  @override
  Future<Set<String>> loadBlockedUserIds() async {
    final blockerId = auth.getCurrentUserId();

    final rows = await _supabase
        .from(_blocksTable)
        .select('blocked_id')
        .eq('blocker_id', blockerId);

    return rows.map((row) => row['blocked_id'] as String).toSet();
  }

  @override
  Future<List<UserProfile>> loadBlockedUsers() async {
    final blockerId = auth.getCurrentUserId();

    final rows = await _supabase
        .from(_blocksTable)
        .select('created_at, profiles!blocked_id(*)')
        .eq('blocker_id', blockerId)
        .order('created_at', ascending: false);

    return rows
        .map((row) => row['profiles'])
        .whereType<Map<String, dynamic>>()
        .map(UserProfile.fromMap)
        .toList(growable: false);
  }
}
