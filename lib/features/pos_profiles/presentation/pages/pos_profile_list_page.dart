import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import 'pos_profile_detail_page.dart';
import '../controllers/pos_profiles_controller.dart';
import '../state/pos_profiles_state.dart';

class PosProfileListPage extends ConsumerStatefulWidget {
  const PosProfileListPage({super.key});

  @override
  ConsumerState<PosProfileListPage> createState() => _PosProfileListPageState();
}

class _PosProfileListPageState extends ConsumerState<PosProfileListPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String? username = ref.read(authControllerProvider).session?.username;
      ref
          .read(posProfilesControllerProvider.notifier)
          .loadPosProfiles(refreshFilters: true, username: username);
    });
  }

  @override
  Widget build(BuildContext context) {
    final PosProfilesState state = ref.watch(posProfilesControllerProvider);
    final PosProfilesController controller = ref.read(
      posProfilesControllerProvider.notifier,
    );

    if (state.status == PosProfilesStatus.loading &&
        state.posProfiles.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == PosProfilesStatus.error && state.posProfiles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                state.errorMessage ?? 'Failed to load POS profile',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => controller.loadPosProfiles(refreshFilters: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.posProfiles.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No POS profile found for the logged-in default user.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return PosProfileDetailPage(
      posProfileId: state.posProfiles.first.id,
      showBackButton: false,
      showMenuButton: true,
      title: 'POS Profile',
    );
  }
}
