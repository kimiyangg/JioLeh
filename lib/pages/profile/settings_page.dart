import 'package:flutter/material.dart';

import 'package:jio_leh/app/service_provider.dart';
import 'package:jio_leh/pages/profile/blocked_accounts_page.dart';
import 'package:jio_leh/pages/profile/community_guidelines_page.dart';
import 'package:jio_leh/pages/profile/settings_page_model.dart';
import 'package:jio_leh/pages/profile/widgets/delete_account_dialog.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_dialog.dart';
import 'package:jio_leh/widgets/app_page_header.dart';
import 'package:jio_leh/widgets/app_snack_bar.dart';

/// Account and safety settings: community guidelines, blocked accounts, log
/// out, and account deletion.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const SettingsPage());
  }

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final SettingsPageModel _model;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;

    final services = ServiceProvider.of(context)!;
    _model = SettingsPageModel(account: services.account, auth: services.auth)
      ..addListener(_rebuild);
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

  Future<void> _logOut() async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'You can sign back in any time.',
      confirmLabel: 'Log out',
    );
    if (!confirmed || !mounted) return;

    await _model.signOut();
    if (!mounted) return;

    // The auth gate at the root swaps in the sign-in screen once the session
    // ends, so this screen only has to get out of the way.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDeleteAccountDialog(context);
    if (!confirmed || !mounted) return;

    final deleted = await _model.deleteAccount();
    if (!mounted) return;

    if (!deleted) {
      context.showAppSnackBar(
        _model.error ?? 'Could not delete your account.',
        kind: SnackBarKind.error,
      );
      return;
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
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
              const AppPageHeader(title: 'Settings'),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    _SettingsTile(
                      icon: Icons.shield_outlined,
                      label: 'Community Guidelines',
                      onTap: () => Navigator.of(
                        context,
                      ).push(CommunityGuidelinesPage.route()),
                    ),
                    _SettingsTile(
                      icon: Icons.block,
                      label: 'Blocked accounts',
                      onTap: () => Navigator.of(
                        context,
                      ).push(BlockedAccountsPage.route()),
                    ),
                    const Divider(height: 32),
                    _SettingsTile(
                      icon: Icons.logout,
                      label: 'Log out',
                      onTap: _model.isDeleting ? null : _logOut,
                    ),
                    _SettingsTile(
                      icon: Icons.delete_forever,
                      label: 'Delete account',
                      isDestructive: true,
                      trailing: _model.isDeleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: _model.isDeleting ? null : _deleteAccount,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        'Deleting your account removes your profile, pins, '
                        'reviews, photos, OpenJios, and messages for good.',
                        style: TextStyle(
                          fontSize: context.scaledFont(AppTextSizes.caption),
                          color: AppColors.lightSubtitle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row in the settings list.
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.danger : AppColors.lightText;

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(
          fontSize: context.scaledFont(AppTextSizes.body),
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}
