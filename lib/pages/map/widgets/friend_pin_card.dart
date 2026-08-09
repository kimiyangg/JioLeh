import 'package:flutter/material.dart';

import 'package:jio_leh/models/user_pin.dart';
import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_avatar.dart';
import 'package:jio_leh/widgets/app_star_rating.dart';
import 'package:jio_leh/widgets/sentiment_chip.dart';

/// The actions offered on a review that is not yours.
enum _PinCardMenuAction { report, block, delete }

/// One friend's rating, review, and photos for a shared place, shown on
/// [SharedPlaceDetailsPage]. [profile] is null if the friend's profile
/// couldn't be loaded; the card falls back to a placeholder name/avatar.
class FriendPinCard extends StatelessWidget {
  const FriendPinCard({
    super.key,
    required this.profile,
    required this.pin,
    required this.photoUrls,
    required this.isCurrentUser,
    this.onReport,
    this.onBlock,
    this.onDelete,
  });

  final UserProfile? profile;
  final UserPin pin;
  final List<String> photoUrls;
  final bool isCurrentUser;

  /// Reports this review. Offered on other people's reviews.
  final VoidCallback? onReport;

  /// Blocks whoever wrote this review. Offered on other people's reviews.
  final VoidCallback? onBlock;

  /// Deletes this review. Offered on the user's own review.
  final VoidCallback? onDelete;

  /// The ••• menu on a review: report or block on someone else's, delete on
  /// your own. Renders nothing when the caller passes no actions.
  Widget _buildMenu() {
    final actions = <_PinCardMenuAction>[
      if (!isCurrentUser && onReport != null) _PinCardMenuAction.report,
      if (!isCurrentUser && onBlock != null) _PinCardMenuAction.block,
      if (isCurrentUser && onDelete != null) _PinCardMenuAction.delete,
    ];

    if (actions.isEmpty) return const SizedBox.shrink();

    return PopupMenuButton<_PinCardMenuAction>(
      tooltip: 'More options',
      icon: const Icon(Icons.more_horiz, size: 20),
      onSelected: (action) {
        switch (action) {
          case _PinCardMenuAction.report:
            onReport?.call();
          case _PinCardMenuAction.block:
            onBlock?.call();
          case _PinCardMenuAction.delete:
            onDelete?.call();
        }
      },
      itemBuilder: (context) => [
        for (final action in actions)
          PopupMenuItem(
            value: action,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                switch (action) {
                  _PinCardMenuAction.report => Icons.flag_outlined,
                  _PinCardMenuAction.block => Icons.block,
                  _PinCardMenuAction.delete => Icons.delete_outline,
                },
                color: action == _PinCardMenuAction.report
                    ? null
                    : AppColors.danger,
              ),
              title: Text(
                switch (action) {
                  _PinCardMenuAction.report => 'Report this review',
                  _PinCardMenuAction.block => 'Block this user',
                  _PinCardMenuAction.delete => 'Delete my review',
                },
                style: TextStyle(
                  color: action == _PinCardMenuAction.report
                      ? null
                      : AppColors.danger,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = profile?.avatarUrl;
    final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;
    final rating = pin.rating ?? 0;
    final review = pin.review?.trim() ?? '';
    final sentiment = pin.sentiment;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppAvatar(
                  radius: 18,
                  image: hasAvatar ? NetworkImage(avatarUrl) : null,
                  placeholder: Icons.person,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    profile?.displayName ?? 'Unknown friend',
                    style: TextStyle(
                      fontSize: context.scaledFont(AppTextSizes.body),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isCurrentUser)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightWidgetBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'You',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppTextSizes.caption,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                _buildMenu(),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AppStarRating(rating: rating.toDouble(), size: 20),
                if (sentiment != null) ...[
                  const Spacer(),
                  SentimentChip(sentiment: sentiment),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              review.isEmpty ? 'No review written.' : review,
              style: TextStyle(
                fontSize: context.scaledFont(AppTextSizes.body),
                fontStyle: review.isEmpty ? FontStyle.italic : FontStyle.normal,
                color: review.isEmpty
                    ? AppColors.lightSubtitle
                    : AppColors.lightText,
              ),
            ),
            if (photoUrls.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final url in photoUrls)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        url,
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(
                            width: 90,
                            height: 90,
                            child: ColoredBox(
                              color: Colors.black12,
                              child: Icon(Icons.broken_image),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
