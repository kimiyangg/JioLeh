import 'package:flutter/material.dart';

import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/util/birthday.dart';
import 'package:jio_leh/widgets/app_avatar.dart';
import 'package:jio_leh/widgets/app_secondary_button.dart';

/// The safety actions offered on someone else's profile.
enum _ProfileMenuAction { report, block }

/// Organism — the profile card: avatar + name/username, bio, birthday, and
/// either the owner actions (Edit / Share) or the Add-Friend button.
///
/// A dumb widget: it takes the [profile] and callbacks; the page owns the state
/// and navigation.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.profile,
    required this.isOwnProfile,
    required this.onEdit,
    required this.onShare,
    required this.isSendingRequest,
    required this.requestSent,
    required this.isAlreadyFriend,
    required this.onAddFriend,
    this.onSettings,
    this.onReport,
    this.onBlock,
  });

  final UserProfile? profile;
  final bool isOwnProfile;
  final VoidCallback? onEdit;
  final VoidCallback? onShare;
  final bool isSendingRequest;
  final bool requestSent;
  final bool isAlreadyFriend;
  final VoidCallback? onAddFriend;

  /// Opens settings. Only shown on the user's own profile.
  final VoidCallback? onSettings;

  /// Reports this profile. Only shown on someone else's profile.
  final VoidCallback? onReport;

  /// Blocks this user. Only shown on someone else's profile.
  final VoidCallback? onBlock;

  @override
  Widget build(BuildContext context) {
    final nameSize = context.scaledFont(AppTextSizes.button);
    final labelSize = context.scaledFont(AppTextSizes.label);

    final avatarUrl = profile?.avatarUrl;
    final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.elements),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppAvatar(
                  radius: 30,
                  image: hasAvatar ? NetworkImage(avatarUrl) : null,
                  placeholder: Icons.person,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 0, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.displayName ?? "",
                          style: TextStyle(
                            fontSize: nameSize,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text("@${profile?.username ?? ""}"),
                      ],
                    ),
                  ),
                ),
                if (isOwnProfile && onSettings != null)
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: onSettings,
                    icon: const Icon(Icons.settings),
                  )
                // Reporting and blocking live behind the same menu on every
                // screen that shows someone else's content, so users always
                // know where to look for them.
                else if (!isOwnProfile && (onReport != null || onBlock != null))
                  PopupMenuButton<_ProfileMenuAction>(
                    tooltip: 'More options',
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (action) {
                      switch (action) {
                        case _ProfileMenuAction.report:
                          onReport?.call();
                        case _ProfileMenuAction.block:
                          onBlock?.call();
                      }
                    },
                    itemBuilder: (context) => [
                      if (onReport != null)
                        const PopupMenuItem(
                          value: _ProfileMenuAction.report,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.flag_outlined),
                            title: Text('Report this profile'),
                          ),
                        ),
                      if (onBlock != null)
                        const PopupMenuItem(
                          value: _ProfileMenuAction.block,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.block, color: AppColors.danger),
                            title: Text(
                              'Block this user',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile?.bio ?? UserProfile.defaultBio,
                    style: TextStyle(fontSize: labelSize),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(Icons.cake, size: 15),
                      const SizedBox(width: 10),
                      Text(formatBirthday(profile?.birthday)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            if (isOwnProfile)
              Row(
                children: [
                  Expanded(
                    child: AppSecondaryButton(
                      label: "Edit Profile",
                      icon: Icons.edit,
                      backgroundColor: AppColors.darkButton,
                      onPressed: onEdit,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: AppSecondaryButton(
                      label: "Share Code",
                      icon: Icons.share,
                      onPressed: onShare,
                    ),
                  ),
                ],
              )
            else if (!isOwnProfile && profile != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: isAlreadyFriend
                      ? FilledButton.icon(
                          onPressed: null,
                          icon: const Icon(Icons.check),
                          label: const Text('Friends'),
                        )
                      : FilledButton.icon(
                          onPressed: isSendingRequest || requestSent
                              ? null
                              : onAddFriend,
                          icon: isSendingRequest
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  requestSent ? Icons.check : Icons.person_add,
                                ),
                          label: Text(
                            requestSent
                                ? 'Friend Request Sent'
                                : isSendingRequest
                                ? 'Sending...'
                                : 'Add as Friend',
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
