/// The kinds of user-generated content a person can report. Each [dbValue]
/// matches the `content_reports.content_type` check constraint, so keep the two
/// in sync if either changes.
enum ReportedContentType {
  pinReview('pin_review', 'review'),
  chatMessage('chat_message', 'message'),
  profile('profile', 'profile'),
  openJio('open_jio', 'OpenJio');

  const ReportedContentType(this.dbValue, this.label);

  /// The value stored in `content_reports.content_type`.
  final String dbValue;

  /// How the content is named in messages shown to the user, as in
  /// "Thanks for reporting this review."
  final String label;
}

/// Why a person is reporting something. Each [dbValue] matches the
/// `content_reports.reason` check constraint.
enum ReportReason {
  spam('spam', 'Spam or scam'),
  harassment('harassment', 'Harassment or bullying'),
  hateSpeech('hate_speech', 'Hate speech'),
  sexualContent('sexual_content', 'Sexual or explicit content'),
  violence('violence', 'Violence or threats'),
  other('other', 'Something else');

  const ReportReason(this.dbValue, this.label);

  /// The value stored in `content_reports.reason`.
  final String dbValue;

  /// The wording shown in the report sheet.
  final String label;
}

/// A report the current user has filed. The app keeps these so it can hide
/// content from the person who reported it straight away, without waiting for a
/// moderator.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.contentType,
    required this.contentId,
    required this.reason,
    this.details,
    required this.createdAt,
  });

  final String id;
  final ReportedContentType contentType;
  final String contentId;
  final ReportReason reason;
  final String? details;
  final DateTime createdAt;

  /// Builds a report from a `content_reports` row.
  ///
  /// Rows written by a newer app version can carry a type or reason this build
  /// does not know; those fall back to [ReportedContentType.profile] and
  /// [ReportReason.other] rather than throwing.
  factory ContentReport.fromMap(Map<String, dynamic> map) {
    return ContentReport(
      id: map['id'] as String,
      contentType: ReportedContentType.values.firstWhere(
        (type) => type.dbValue == map['content_type'],
        orElse: () => ReportedContentType.profile,
      ),
      contentId: map['content_id'] as String,
      reason: ReportReason.values.firstWhere(
        (reason) => reason.dbValue == map['reason'],
        orElse: () => ReportReason.other,
      ),
      details: map['details'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
