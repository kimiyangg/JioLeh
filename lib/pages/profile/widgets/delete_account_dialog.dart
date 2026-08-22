import 'package:flutter/material.dart';

import 'package:jio_leh/theme.dart';

/// The confirmation step before an account is deleted. Returns true only when
/// the user has read what goes and typed the confirmation word.
///
/// Deletion is immediate and permanent, so a single "Are you sure?" is not
/// enough friction: the user has to type [_confirmWord] to arm the button.
Future<bool> showDeleteAccountDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => const _DeleteAccountDialog(),
  );

  return confirmed ?? false;
}

const _confirmWord = 'DELETE';

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();

  bool get _canDelete => _controller.text.trim().toUpperCase() == _confirmWord;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.warning_amber_rounded,
        size: 40,
        color: AppColors.danger,
      ),
      title: const Text('Delete your account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This deletes your profile, pinned spots, reviews, photos, '
            'OpenJios, chat messages, friends, and points. It happens straight '
            'away and cannot be undone.',
          ),
          const SizedBox(height: 16),
          const Text('Type $_confirmWord to confirm.'),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: _confirmWord,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: _canDelete ? () => Navigator.pop(context, true) : null,
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}
