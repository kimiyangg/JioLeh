import 'package:flutter/material.dart';

import 'package:jio_leh/app/service_provider.dart';
import 'package:jio_leh/models/user_profile.dart';
import 'package:jio_leh/pages/auth/widgets/brand_loading_animation.dart';
import 'package:jio_leh/pages/profile/blocked_accounts_page_model.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_avatar.dart';
import 'package:jio_leh/widgets/app_dialog.dart';
import 'package:jio_leh/widgets/app_page_header.dart';
import 'package:jio_leh/widgets/app_snack_bar.dart';

/// The accounts the user has blocked, with a way to unblock them again.
class BlockedAccountsPage extends StatefulWidget {
  const BlockedAccountsPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const BlockedAccountsPage());
  }

  @override
  State<BlockedAccountsPage> createState() => _BlockedAccountsPageState();
}

class _BlockedAccountsPageState extends State<BlockedAccountsPage> {
  late final BlockedAccountsPageModel _model;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;

    final services = ServiceProvider.of(context)!;
    _model = BlockedAccountsPageModel(moderation: services.moderation)
      ..addListener(_rebuild)
      ..load();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (_didInit) {
      _model
        ..removeListener(_rebuild)
        ..dispose();
    }
    super.dispose();
  }

  Future<void> _unblock(UserProfile profile) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Unblock ${profile.displayName}?',
      message:
          'You will see their pins and messages again, and they will see '
          'yours.',
      confirmLabel: 'Unblock',
    );
    if (!confirmed || !mounted) return;

    final unblocked = await _model.unblock(profile);
    if (!mounted) return;

    context.showAppSnackBar(
      unblocked
          ? '${profile.displayName} is unblocked.'
          : 'Could not unblock ${profile.displayName}.',
      kind: unblocked ? SnackBarKind.success : SnackBarKind.error,
    );
  }

  Widget _buildBody() {
    if (_model.isLoading) {
      return const Center(child: BrandLoadingAnimation.compact());
    }

    final error = _model.error;
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(onPressed: _model.load, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_model.blocked.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'You have not blocked anyone.\n\nYou can block someone from their '
            'profile, or while reporting their content.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: _model.blocked.length,
      itemBuilder: (context, index) {
        final profile = _model.blocked[index];
        final avatarUrl = profile.avatarUrl;
        final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: AppAvatar(
            radius: 20,
            image: hasAvatar ? NetworkImage(avatarUrl) : null,
            placeholder: Icons.person,
          ),
          title: Text(
            profile.displayName,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text('@${profile.username}'),
          trailing: TextButton(
            onPressed: () => _unblock(profile),
            child: const Text('Unblock'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppPageHeader(title: 'Blocked accounts'),
              const SizedBox(height: 8),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }
}
