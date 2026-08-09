import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_primary_button.dart';
import 'package:jio_leh/widgets/app_text_field.dart';

/// What the user chose in [showReportContentSheet].
class ReportSubmission {
  const ReportSubmission({required this.reason, this.details});

  final ReportReason reason;
  final String? details;
}

/// Asks why the user is reporting something. Returns null if they back out.
///
/// The sheet only collects the reason; the caller files the report, so this
/// widget stays free of services.
Future<ReportSubmission?> showReportContentSheet({
  required BuildContext context,
  required ReportedContentType contentType,
}) {
  return showModalBottomSheet<ReportSubmission>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => _ReportContentSheet(contentType: contentType),
  );
}

class _ReportContentSheet extends StatefulWidget {
  const _ReportContentSheet({required this.contentType});

  final ReportedContentType contentType;

  @override
  State<_ReportContentSheet> createState() => _ReportContentSheetState();
}

class _ReportContentSheetState extends State<_ReportContentSheet> {
  final _detailsController = TextEditingController();
  ReportReason? _reason;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason;
    if (reason == null) return;

    final details = _detailsController.text.trim();
    Navigator.pop(
      context,
      ReportSubmission(
        reason: reason,
        details: details.isEmpty ? null : details,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Lift the sheet above the keyboard while the details field has focus.
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report this ${widget.contentType.label}',
              style: TextStyle(
                fontSize: context.scaledFont(AppTextSizes.subtitle),
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'We review every report and take down anything that breaks our '
              'community guidelines, usually within 24 hours.',
              style: TextStyle(
                fontSize: context.scaledFont(AppTextSizes.label),
                color: AppColors.lightSubtitle,
              ),
            ),
            const SizedBox(height: 16),
            for (final reason in ReportReason.values)
              _ReasonTile(
                reason: reason,
                isSelected: _reason == reason,
                onTap: () => setState(() => _reason = reason),
              ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _detailsController,
              hintText: 'Anything else we should know? (optional)',
              height: 110,
              maxLines: 3,
              // `content_reports.details` is capped at 500 characters, so stop
              // the user typing past what the database will accept.
              inputFormatters: [LengthLimitingTextInputFormatter(500)],
            ),
            const SizedBox(height: 8),
            AppPrimaryButton(
              label: 'Submit report',
              onPressed: _reason == null ? null : _submit,
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One selectable reason row in the report sheet.
class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    required this.reason,
    required this.isSelected,
    required this.onTap,
  });

  final ReportReason reason;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.elements),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected ? LogoColors.forestLogo : Colors.grey,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                reason.label,
                style: TextStyle(
                  fontSize: context.scaledFont(AppTextSizes.body),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
