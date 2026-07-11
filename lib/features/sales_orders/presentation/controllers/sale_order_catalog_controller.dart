import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/controllers/items_controller.dart';
import '../../../items/presentation/state/items_state.dart';
import '../../../pos/presentation/controllers/pos_catalog_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';

final saleOrderCatalogControllerProvider =
    StateNotifierProvider<PosCatalogController, ItemsState>((Ref ref) {
      final String username =
          ref.watch(authControllerProvider).session?.username ?? '';
      return PosCatalogController(
        apiClient: ref.watch(frappeApiClientProvider),
        repository: ref.watch(posCatalogRepositoryProvider),
        getItemGroupsUseCase: ref.watch(getItemGroupsUseCaseProvider),
        posProfilesController: ref.watch(posProfilesControllerProvider.notifier),
        username: username,
      );
    });
