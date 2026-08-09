import 'package:flutter/material.dart';

import 'package:jio_leh/app/service_provider.dart';
import 'package:jio_leh/pages/auth/widgets/brand_loading_animation.dart';
import 'package:jio_leh/pages/profile/models/pinned_spot_entry.dart';
import 'package:jio_leh/pages/profile/my_pinned_spots_page_model.dart';
import 'package:jio_leh/pages/profile/widgets/pinned_spot_card.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_dialog.dart';
import 'package:jio_leh/widgets/app_page_header.dart';
import 'package:jio_leh/widgets/app_snack_bar.dart';

/// Pushes the full grid of every place the current user has pinned.
Future<void> showMyPinnedSpotsPage(BuildContext context) {
  return Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const MyPinnedSpotsPage()));
}

class MyPinnedSpotsPage extends StatefulWidget {
  const MyPinnedSpotsPage({super.key});

  @override
  State<MyPinnedSpotsPage> createState() => _MyPinnedSpotsPageState();
}

class _MyPinnedSpotsPageState extends State<MyPinnedSpotsPage> {
  late final MyPinnedSpotsPageModel _model;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;

    final services = ServiceProvider.of(context)!;
    _model = MyPinnedSpotsPageModel(pins: services.pins, auth: services.auth)
      ..addListener(_rebuild)
      ..load();
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _model
      ..removeListener(_rebuild)
      ..dispose();
    super.dispose();
  }

  Widget _buildBody() {
    if (_model.isLoading) {
      return const Center(child: BrandLoadingAnimation());
    }

    if (_model.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Could not load your pinned spots: ${_model.error}',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_model.entries.isEmpty) {
      return const Center(child: Text('No pinned spots yet.'));
    }

    return GridView.builder(
      padding: const EdgeInsets.only(top: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemCount: _model.entries.length,
      itemBuilder: (context, index) {
        final entry = _model.entries[index];
        return PinnedSpotCard(
          entry: entry,
          onDelete: () => _deleteEntry(entry),
        );
      },
    );
  }

  /// Deletes one of the user's own pins after confirmation. This is how a user
  /// takes down their own review, rating, or photos.
  Future<void> _deleteEntry(PinnedSpotEntry entry) async {
    final name = entry.pin.customName ?? entry.place.name;

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete your pin at $name?',
      message:
          'Your rating, review, and photos for this place will be removed '
          'for good.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final deleted = await _model.deleteEntry(entry);
    if (!mounted) return;

    context.showAppSnackBar(
      deleted ? 'Pin deleted.' : 'Could not delete this pin.',
      kind: deleted ? SnackBarKind.success : SnackBarKind.error,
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
              const AppPageHeader(title: 'My Pinned Spots'),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }
}
