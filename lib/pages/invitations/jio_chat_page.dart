import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:jio_leh/app/service_provider.dart';
import 'package:jio_leh/models/content_report.dart';
import 'package:jio_leh/models/jio_chat_message.dart';
import 'package:jio_leh/models/open_jio_event.dart';
import 'package:jio_leh/pages/auth/widgets/brand_loading_animation.dart';
import 'package:jio_leh/services/jio_chat_service.dart';
import 'package:jio_leh/services/moderation_service.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/util/content_filter.dart';
import 'package:jio_leh/widgets/app_dialog.dart';
import 'package:jio_leh/widgets/app_page_header.dart';
import 'package:jio_leh/widgets/app_snack_bar.dart';
import 'package:jio_leh/widgets/report_content_sheet.dart';

/// The safety actions offered on someone else's chat message.
enum _MessageAction { report, block }

/// Group chat for a single Open Jio invite. Only the creator and accepted
/// invitees can reach this screen (enforced by RLS on the server).
class JioChatPage extends StatefulWidget {
  const JioChatPage({super.key, required this.event});

  final OpenJioEvent event;

  @override
  State<JioChatPage> createState() => _JioChatPageState();
}

class _JioChatPageState extends State<JioChatPage> {
  late final JioChatService _chat;
  late final ModerationService _moderation;
  late final String _eventId;
  late final String _currentUserId;

  /// Senders this user has blocked and messages they have reported. Both are
  /// hidden from this device immediately, so the user never has to see the
  /// content again while a moderator works through the report.
  final Set<String> _blockedSenderIds = {};
  final Set<String> _reportedMessageIds = {};

  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();

  final List<JioChatMessage> _messages = [];
  bool _loading = true;
  bool _hasError = false;
  bool _sending = false;

  void Function()? _unsubscribe;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;

    final services = ServiceProvider.of(context)!;
    _chat = services.jioChat;
    _moderation = services.moderation;
    _currentUserId = services.auth.getCurrentUserId();
    _eventId = widget.event.id!;

    _loadAndSubscribe();
  }

  /// Loads what this user has already blocked or reported, so hidden messages
  /// stay hidden across sessions. Best-effort: the chat still opens if it
  /// fails.
  Future<void> _loadModerationState() async {
    try {
      final blocked = await _moderation.loadBlockedUserIds();
      final reports = await _moderation.loadMyReports();
      if (!mounted) return;

      setState(() {
        _blockedSenderIds
          ..clear()
          ..addAll(blocked);
        _reportedMessageIds
          ..clear()
          ..addAll(
            reports
                .where(
                  (report) =>
                      report.contentType == ReportedContentType.chatMessage,
                )
                .map((report) => report.contentId),
          );
      });
    } catch (_) {
      // Nothing to hide is the safe fallback for a chat the user can already
      // see; reporting and blocking still work from the message menu.
    }
  }

  /// Whether [message] should be shown to this user.
  bool _isVisible(JioChatMessage message) {
    return !_blockedSenderIds.contains(message.senderId) &&
        !_reportedMessageIds.contains(message.id);
  }

  Future<void> _loadAndSubscribe() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });

    unawaited(_loadModerationState());

    try {
      final history = await _chat.loadMessages(_eventId);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(history);
        _loading = false;
      });
      _scrollToBottom();

      // Start listening AFTER history loads so we don't miss or duplicate rows.
      _unsubscribe = _chat.subscribeToMessages(_eventId, _onNewMessage);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  void _onNewMessage(JioChatMessage message) {
    if (!mounted) return;
    // Realtime can echo back our own insert; skip anything we already have.
    if (_messages.any((m) => m.id == message.id)) return;
    setState(() => _messages.add(message));
    _scrollToBottom();
  }

  Future<void> _sendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _sending) return;

    // Screen the message before it reaches anyone else. The text stays in the
    // box so the user can edit it rather than retype it.
    if (!ContentFilter.check(text).isAllowed) {
      _showError(ContentCheck.messageFor('message'));
      return;
    }

    _textController.clear();
    setState(() => _sending = true);
    try {
      await _chat.sendText(_eventId, text);
    } catch (_) {
      _showError('Failed to send message.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendPhoto() async {
    if (_sending) return;
    final photo = await _picker.pickImage(source: ImageSource.gallery);
    if (photo == null) return;

    setState(() => _sending = true);
    try {
      await _chat.sendPhoto(_eventId, photo);
    } catch (_) {
      _showError('Failed to send photo.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    context.showAppSnackBar(message, kind: SnackBarKind.error);
  }

  void _scrollToBottom() {
    // Wait one frame so the new item is laid out before we scroll.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: AppPageHeader(title: widget.event.caption),
            ),
            Expanded(child: _buildBody()),
            _buildComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: BrandLoadingAnimation.compact());
    }
    if (_hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Failed to load chat.'),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadAndSubscribe,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    final visible = _messages.where(_isVisible).toList();

    if (visible.isEmpty) {
      return const Center(child: Text('No messages yet. Say hi!'));
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: visible.length,
      itemBuilder: (context, index) => _buildBubble(visible[index]),
    );
  }

  /// Offers reporting and blocking on someone else's message. Reached by
  /// long-pressing the bubble, the usual place for message actions.
  Future<void> _showMessageActions(JioChatMessage message) async {
    if (message.senderId == _currentUserId) return;

    final action = await showModalBottomSheet<_MessageAction>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Report this message'),
              onTap: () => Navigator.pop(sheetContext, _MessageAction.report),
            ),
            ListTile(
              leading: const Icon(Icons.block, color: AppColors.danger),
              title: Text(
                'Block ${message.senderName}',
                style: const TextStyle(color: AppColors.danger),
              ),
              onTap: () => Navigator.pop(sheetContext, _MessageAction.block),
            ),
          ],
        ),
      ),
    );

    if (action == null || !mounted) return;

    switch (action) {
      case _MessageAction.report:
        await _reportMessage(message);
      case _MessageAction.block:
        await _blockSender(message);
    }
  }

  Future<void> _reportMessage(JioChatMessage message) async {
    final submission = await showReportContentSheet(
      context: context,
      contentType: ReportedContentType.chatMessage,
    );
    if (submission == null || !mounted) return;

    try {
      await _moderation.reportContent(
        contentType: ReportedContentType.chatMessage,
        contentId: message.id,
        contentOwnerId: message.senderId,
        reason: submission.reason,
        details: submission.details,
      );
    } on AlreadyReported {
      // Already on file; hiding it again is still the right outcome.
    } catch (_) {
      _showError('Could not send your report. Please try again.');
      return;
    }

    if (!mounted) return;
    setState(() => _reportedMessageIds.add(message.id));
    context.showAppSnackBar(
      'Thanks for reporting. This message is hidden for you and we will '
      'review it within 24 hours.',
      kind: SnackBarKind.success,
    );
  }

  Future<void> _blockSender(JioChatMessage message) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Block ${message.senderName}?',
      message:
          'You will not see their messages, pins, or reviews, and they '
          'will not see yours. You can undo this in Settings.',
      confirmLabel: 'Block',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await _moderation.blockUser(message.senderId);
    } catch (_) {
      _showError('Could not block ${message.senderName}. Please try again.');
      return;
    }

    if (!mounted) return;
    setState(() => _blockedSenderIds.add(message.senderId));
    context.showAppSnackBar(
      '${message.senderName} is blocked.',
      kind: SnackBarKind.success,
    );
  }

  Widget _buildBubble(JioChatMessage message) {
    final isMine = message.senderId == _currentUserId;
    final theme = Theme.of(context);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: isMine ? null : () => _showMessageActions(message),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72,
          ),
          decoration: BoxDecoration(
            color: isMine
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadii.elements),
          ),
          child: Column(
            crossAxisAlignment: isMine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (!isMine)
                Text(message.senderName, style: theme.textTheme.labelSmall),
              if (message.hasImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    message.imageUrl!,
                    loadingBuilder: (context, child, progress) =>
                        progress == null
                        ? child
                        : const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image),
                  ),
                ),
              if (message.hasText)
                Text(
                  message.content!,
                  style: TextStyle(
                    color: isMine
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.photo_outlined),
            onPressed: _sending ? null : _sendPhoto,
          ),
          Expanded(
            child: TextField(
              controller: _textController,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendText(),
              decoration: const InputDecoration(
                hintText: 'Message…',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: _sending ? null : _sendText,
          ),
        ],
      ),
    );
  }
}
