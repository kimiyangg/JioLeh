import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:jio_leh/services/account_service.dart';
import 'package:jio_leh/services/auth_service.dart';
import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/util/username_rule.dart';

/// The real [AccountService] used in production, backed by Supabase.
/// Write a sibling class if a new backend is needed in the future.
class SupabaseAccountService extends AccountService {
  final AuthService auth;
  final SupabaseClient _supabase;

  // Static table name for user profiles in the database
  static const _tableName = 'profiles';

  SupabaseAccountService({required SupabaseClient client, required this.auth})
    : _supabase = client;

  @override
  Future<bool> profileExists() async {
    // Returns whether the current user has a profile row (whether they have completed onboarding)
    final userId = auth.getCurrentUserId();

    final row = await _supabase
        .from(_tableName)
        .select('id')
        .eq('id', userId)
        .maybeSingle();

    return row != null;
  }

  @override
  Future<void> createProfile({
    String? username,
    required String displayName,
    DateTime? birthday,
    XFile? avatarFile,
  }) async {
    // Inserts the current user's profile row
    final userId = auth.getCurrentUserId();

    if (await profileExists()) {
      throw const ProfileAlreadyExists();
    }

    String? avatarUrl;
    if (avatarFile != null) {
      avatarUrl = await _uploadAvatar(avatarFile, userId);
    }

    // A generated username can randomly collide with an existing one, so keep
    // generating a fresh code and retrying until the insert succeeds.
    while (true) {
      // Fall back to a generated username when the caller doesn't supply one.
      final inputUserName = username ?? UsernameRule.generate();
      try {
        await _supabase.from(_tableName).insert({
          'id': userId,
          'username': inputUserName,
          'display_name': displayName,
          'bio': UserProfile.defaultBio,
          'avatar_url': avatarUrl,
          if (birthday != null)
            'birthday': birthday.toIso8601String().split('T').first,
        });

        return;
      } on PostgrestException catch (e) {
        // What to do depends only on the error code + whether the user gave a
        // username. That decision lives in [decideAccountInsertAction] so it can be
        // unit-tested without a database.
        final action = decideAccountInsertAction(
          errorCode: e.code,
          usernameGiven: username != null,
        );
        if (action == InsertAction.nameTaken) {
          throw const UsernameTaken();
        }
        if (action == InsertAction.unknownError) {
          rethrow;
        }
        // InsertAction.retry: loop again with a fresh generated username.
      }
    }
    //
  }

  @override
  Future<void> joinDemoCommunity() async {
    await _supabase.rpc('join_demo_community');
  }

  /// Uploads [photo] to the profile-photos bucket under the user's own folder
  /// and returns its public URL.
  Future<String> _uploadAvatar(XFile photo, String userId) async {
    final extension = photo.path.split('.').last.toLowerCase();
    final path = '$userId/avatar.$extension';
    final bytes = await photo.readAsBytes();

    await _supabase.storage
        .from('profile-photos')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: photo.mimeType),
        );

    // Re-uploads reuse this path, so the public URL is unchanged and image
    // caches keep serving the old photo. A changing query param busts them.
    final publicUrl = _supabase.storage
        .from('profile-photos')
        .getPublicUrl(path);
    return '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<UserProfile?> findByUsername(String username) async {
    final row = await _supabase
        .from(_tableName)
        .select()
        .eq('username', username)
        .maybeSingle();

    return row == null ? null : UserProfile.fromMap(row);
  }

  @override
  Future<UserProfile> getUserProfile() async {
    // Retrieves the current user's profile row from the 'profiles' table.
    final userId = auth.getCurrentUserId();

    final profile = await _supabase
        .from(_tableName)
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (profile == null) {
      throw StateError('Profile not found for user ID: $userId');
    }

    return UserProfile.fromMap(profile);
  }

  @override
  Future<UserProfile> updateProfile({
    required String displayName,
    String? bio,
    DateTime? birthday,
    XFile? avatarFile,
  }) async {
    final userId = auth.getCurrentUserId();

    // Only touch avatar_url when the caller supplies a new image, so a name- or
    // bio-only edit doesn't wipe the existing photo.
    String? avatarUrl;
    if (avatarFile != null) {
      avatarUrl = await _uploadAvatar(avatarFile, userId);
    }

    final row = await _supabase
        .from(_tableName)
        .update({
          'display_name': displayName,
          'bio': bio,
          'birthday': birthday?.toIso8601String().split('T').first,
          if (avatarFile != null) 'avatar_url': avatarUrl,
        })
        .eq('id', userId)
        .select()
        .single();

    return UserProfile.fromMap(row);
  }

  @override
  Future<UserProfile?> getProfileById(String userId) async {
    final row = await _supabase
        .from(_tableName)
        .select()
        .eq('id', userId)
        .maybeSingle();

    return row == null ? null : UserProfile.fromMap(row);
  }

  @override
  Future<void> deleteAccount() async {
    final userId = auth.getCurrentUserId();

    // Storage files have to go while the user's own storage policies still
    // apply — once the account is gone, nothing can authorise removing them.
    await _removeUploadedFiles(userId);

    // One transaction on the server clears every row the user owns and the
    // sign-in account itself. See the `delete_own_account` migration.
    await _supabase.rpc('delete_own_account');

    // The session now points at a user that no longer exists, so end it before
    // anything else tries to use it.
    await auth.signOut();
  }

  /// Removes the user's pin photos, profile photo, and chat photos from
  /// storage.
  ///
  /// This is the only thing that deletes their files: Postgres rejects direct
  /// deletes from `storage.objects`, so `delete_own_account` cannot do it and
  /// the Storage API has to, while the user's own policies still apply.
  ///
  /// Best-effort all the same — a storage failure must not leave someone unable
  /// to delete their account. Any file that survives is already unreachable,
  /// because the rows naming it are gone.
  Future<void> _removeUploadedFiles(String userId) async {
    try {
      final pins = await _supabase
          .from('user_pins')
          .select('photo_paths')
          .eq('user_id', userId);

      final pinPhotoPaths = pins
          .expand((row) => (row['photo_paths'] as List<dynamic>?) ?? const [])
          .map((path) => path.toString())
          .toList();

      if (pinPhotoPaths.isNotEmpty) {
        await _supabase.storage.from('pin-photos').remove(pinPhotoPaths);
      }

      // Avatars are stored as `<userId>/avatar.<extension>`, and the extension
      // follows whatever the user last uploaded, so list the folder instead of
      // guessing the file name.
      final avatarFiles = await _supabase.storage
          .from('profile-photos')
          .list(path: userId);

      if (avatarFiles.isNotEmpty) {
        await _supabase.storage
            .from('profile-photos')
            .remove(avatarFiles.map((file) => '$userId/${file.name}').toList());
      }

      // Chat photos live under the event's folder, not the user's, so the
      // paths have to be read from the messages before those rows are deleted.
      final messages = await _supabase
          .from('jio_chat_messages')
          .select('image_path')
          .eq('sender_id', userId)
          .not('image_path', 'is', null);

      final chatPhotoPaths = messages
          .map((row) => row['image_path'] as String?)
          .whereType<String>()
          .toList();

      if (chatPhotoPaths.isNotEmpty) {
        await _supabase.storage.from('chat-photos').remove(chatPhotoPaths);
      }
    } catch (e) {
      // Swallowed on purpose: the account delete below is the part that must
      // not be blocked.
      debugPrint('SupabaseAccountService._removeUploadedFiles: $e');
    }
  }
}

/// What [SupabaseAccountService.createProfile] should do when an insert fails.
enum InsertAction { retry, nameTaken, unknownError }

/// Decides what to do when a profile insert fails, from the Postgres
/// [errorCode] and whether the user gave their own username.
///
/// A duplicate (23505) on a generated name → try again with a new one; on a
/// user-chosen name → the name is taken; anything else → an unknown error.
InsertAction decideAccountInsertAction({
  required String? errorCode,
  required bool usernameGiven,
}) {
  const duplicateCode = '23505';
  if (errorCode != duplicateCode) return InsertAction.unknownError;
  return usernameGiven ? InsertAction.nameTaken : InsertAction.retry;
}
