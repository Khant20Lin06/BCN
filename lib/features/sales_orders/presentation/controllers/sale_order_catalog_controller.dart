import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../items/presentation/controllers/items_controller.dart';
import '../../../items/presentation/state/items_state.dart';
import '../../../pos/presentation/controllers/pos_catalog_controller.dart';

final saleOrderCatalogControllerProvider =
    StateNotifierProvider<PosCatalogController, ItemsState>((Ref ref) {
      return PosCatalogController(
        apiClient: ref.watch(frappeApiClientProvider),
        repository: ref.watch(posCatalogRepositoryProvider),
        getItemGroupsUseCase: ref.watch(getItemGroupsUseCaseProvider),
      );
    });
