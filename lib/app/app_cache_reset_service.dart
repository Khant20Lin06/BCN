import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/realtime/frappe_realtime_service.dart';
import '../core/settings/stock_settings_remote_ds.dart';
import '../core/settings/system_settings_remote_ds.dart';
import '../core/storage/local_database.dart';
import '../core/storage/secure_storage_service.dart';
import '../core/utils/app_date_format.dart';
import '../features/auth/data/datasources/auth_remote_ds.dart';
import '../features/brands/presentation/controllers/brands_controller.dart';
import '../features/customers/data/datasources/customer_remote_ds.dart';
import '../features/customers/presentation/controllers/customers_controller.dart';
import '../features/expenses/presentation/controllers/expense_api_providers.dart';
import '../features/expenses/presentation/controllers/expense_entries_controller.dart';
import '../features/expenses/presentation/controllers/expense_entry_form_controller.dart';
import '../features/expenses/presentation/controllers/expense_types_controller.dart';
import '../features/item_groups/presentation/controllers/item_groups_controller.dart';
import '../features/item_prices/presentation/controllers/item_prices_controller.dart';
import '../features/items/data/datasources/item_batch_remote_ds.dart';
import '../features/items/data/datasources/item_lookup_remote_ds.dart';
import '../features/items/data/datasources/item_uom_remote_ds.dart';
import '../features/items/presentation/controllers/items_controller.dart';
import '../features/mode_of_payments/presentation/controllers/mode_of_payments_controller.dart';
import '../features/pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../features/pop/presentation/controllers/pop_cart_controller.dart';
import '../features/pop/presentation/controllers/pop_catalog_controller.dart';
import '../features/pop/presentation/controllers/pop_checkout_draft_controller.dart';
import '../features/purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import '../features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../features/stock_balances/presentation/controllers/stock_balances_controller.dart';
import '../features/suppliers/data/datasources/supplier_remote_ds.dart';
import '../features/suppliers/presentation/controllers/suppliers_controller.dart';
import '../features/users/presentation/controllers/users_controller.dart';
import '../features/warehouses/presentation/controllers/warehouses_controller.dart';

final appCacheResetServiceProvider = Provider<AppCacheResetService>((Ref ref) {
  return AppCacheResetService(ref);
});

class AppCacheResetService {
  AppCacheResetService(this._ref);

  final Ref _ref;

  Future<void> clearAllForServerChange() async {
    await _ref.read(frappeRealtimeServiceProvider).syncSession(null);
    _ref.invalidate(frappeRealtimeServiceProvider);

    await _ref.read(secureStorageServiceProvider).clearServerConfiguration();
    await _ref.read(localDatabaseProvider).clearItems();
    await _ref.read(localDatabaseProvider).clearPosCarts();
    await _ref.read(localDatabaseProvider).clearPopCarts();

    AuthRemoteDataSource.clearRuntimeCache();
    CustomerRemoteDataSource.clearRuntimeCache();
    SupplierRemoteDataSource.clearRuntimeCache();
    StockSettingsRemoteDataSource.clearRuntimeCache();
    SystemSettingsRemoteDataSource.clearRuntimeCache();
    AppDateFormat.reset();
    ItemBatchRemoteDataSource.clearRuntimeCache();
    ItemLookupRemoteDataSource.clearRuntimeCache();
    ItemUomRemoteDataSource.clearRuntimeCache();
    SalesInvoicesController.clearRuntimeCache();
    PurchaseInvoicesController.clearRuntimeCache();
    ExpenseEntryFormController.clearRuntimeCache();

    _ref.invalidate(brandsControllerProvider);
    _ref.invalidate(customersControllerProvider);
    _ref.invalidate(expenseApiClientProvider);
    _ref.invalidate(expenseEntriesControllerProvider);
    _ref.invalidate(expenseTypesControllerProvider);
    _ref.invalidate(itemGroupsControllerProvider);
    _ref.invalidate(itemPricesControllerProvider);
    _ref.invalidate(itemsControllerProvider);
    _ref.invalidate(modeOfPaymentsControllerProvider);
    _ref.invalidate(posProfilesControllerProvider);
    _ref.invalidate(popCartControllerProvider);
    _ref.invalidate(popCatalogControllerProvider);
    _ref.invalidate(popCheckoutDraftProvider);
    _ref.invalidate(purchaseInvoicesControllerProvider);
    _ref.invalidate(salesInvoicesControllerProvider);
    _ref.invalidate(stockBalancesControllerProvider);
    _ref.invalidate(suppliersControllerProvider);
    _ref.invalidate(usersControllerProvider);
    _ref.invalidate(warehousesControllerProvider);
  }
}
