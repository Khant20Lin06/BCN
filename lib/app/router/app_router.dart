import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../navigation/app_navigation_config.dart';
import '../navigation/role_navigation_policy.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/pages/auth_gate_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/login_with_email_link_page.dart';
import '../../features/auth/presentation/pages/server_setup_page.dart';
import '../../features/auth/presentation/state/auth_state.dart';
import '../../features/auth/domain/entities/session_entity.dart';
import '../../core/permissions/app_permission_resolver.dart';
import '../../features/items/presentation/pages/item_detail_page.dart';
import '../../features/items/presentation/pages/item_form_page.dart';
import '../../features/items/presentation/pages/item_list_page.dart';
import '../../features/item_groups/presentation/pages/item_group_detail_page.dart';
import '../../features/item_groups/presentation/pages/item_group_form_page.dart';
import '../../features/item_groups/presentation/pages/item_group_list_page.dart';
import '../../features/brands/presentation/pages/brand_detail_page.dart';
import '../../features/brands/presentation/pages/brand_form_page.dart';
import '../../features/brands/presentation/pages/brand_list_page.dart';
import '../../features/batches/presentation/pages/batch_detail_page.dart';
import '../../features/batches/presentation/pages/batch_form_page.dart';
import '../../features/batches/presentation/pages/batch_list_page.dart';
import '../../features/warehouses/presentation/pages/warehouse_detail_page.dart';
import '../../features/warehouses/presentation/pages/warehouse_form_page.dart';
import '../../features/warehouses/presentation/pages/warehouse_list_page.dart';
import '../../features/territories/presentation/pages/territory_detail_page.dart';
import '../../features/territories/presentation/pages/territory_form_page.dart';
import '../../features/territories/presentation/pages/territory_list_page.dart';
import '../../features/reports/domain/entities/app_report_catalog.dart';
import '../../features/reports/presentation/pages/available_batch_report_page.dart';
import '../../features/reports/presentation/pages/bcn_payment_ledger_report_page.dart';
import '../../features/reports/presentation/pages/frappe_report_page.dart';
import '../../features/reports/presentation/pages/report_catalog_page.dart';
import '../../features/printer_setup/presentation/pages/printer_setup_page.dart';
import '../../features/standalone_receipt/presentation/pages/standalone_receipt_form_page.dart';
import '../../features/sales_orders/presentation/pages/sale_order_list_page.dart';
import '../../features/sales_orders/presentation/pages/sale_order_page.dart';
import '../../features/shell/presentation/pages/app_shell_page.dart';
import '../../features/shell/presentation/pages/theme_customization_page.dart';
import '../../features/expenses/presentation/pages/expense_entry_form_page.dart';
import '../../features/expenses/presentation/pages/expense_types_page.dart';
import '../../features/expenses/presentation/pages/expense_entries_page.dart';
import '../../features/customers/presentation/pages/customer_detail_page.dart';
import '../../features/customers/presentation/pages/customer_form_page.dart';
import '../../features/customers/presentation/pages/customer_list_page.dart';
import '../../features/suppliers/presentation/pages/supplier_detail_page.dart';
import '../../features/suppliers/presentation/pages/supplier_form_page.dart';
import '../../features/suppliers/presentation/pages/supplier_list_page.dart';
import '../../features/purchase_invoices/presentation/pages/purchase_invoice_detail_page.dart';
import '../../features/purchase_invoices/presentation/pages/purchase_invoice_form_page.dart';
import '../../features/purchase_invoices/presentation/pages/purchase_invoice_list_page.dart';
import '../../features/mode_of_payments/presentation/pages/mode_of_payment_detail_page.dart';
import '../../features/mode_of_payments/presentation/pages/mode_of_payment_form_page.dart';
import '../../features/mode_of_payments/presentation/pages/mode_of_payment_list_page.dart';
import '../../features/pos/presentation/pages/pos_cart_page.dart';
import '../../features/pos/presentation/pages/pos_page.dart';
import '../../features/pop/presentation/pages/pop_cart_page.dart';
import '../../features/pop/presentation/pages/pop_page.dart';
import '../../features/sales_invoices/presentation/pages/sales_invoice_detail_page.dart';
import '../../features/sales_invoices/presentation/pages/sales_invoice_form_page.dart';
import '../../features/sales_invoices/presentation/pages/sales_invoice_list_page.dart';
import '../../features/item_prices/presentation/pages/item_price_detail_page.dart';
import '../../features/item_prices/presentation/pages/item_price_form_page.dart';
import '../../features/item_prices/presentation/pages/item_price_list_page.dart';
import '../../features/stock_balances/presentation/pages/stock_balance_detail_page.dart';
import '../../features/stock_balances/presentation/pages/stock_balance_list_page.dart';
import '../../features/stock_taking/presentation/pages/stock_taking_detail_page.dart';
import '../../features/stock_taking/presentation/pages/stock_taking_list_page.dart';
import '../../features/stock_taking/presentation/pages/stock_taking_page.dart';
import '../../features/users/presentation/pages/user_detail_page.dart';
import '../../features/users/presentation/pages/user_form_page.dart';
import '../../core/storage/secure_storage_service.dart';

Future<String?> resolveAppRedirect({
  required AuthState authState,
  required String location,
  required Future<String?> Function() getPreferredBaseUrl,
  required Future<SessionEntity?> Function() getStoredSession,
  required String Function(SessionEntity? session) firstAllowedHome,
  required bool Function(SessionEntity? session, String location)
  canAccessLocation,
  required void Function({String? message}) setUnauthenticated,
}) async {
  const String authGatePath = AppNavigationConfig.authGateRoute;
  const String setupPath = '/setup';
  const String loginPath = '/login';
  const String loginWithEmailLinkPath = '/login-email-link';
  const String forgotPasswordPath = '/forgot-password';
  const String expensesPath = AppNavigationConfig.expensesRoute;
  const String expenseEntriesPath = AppNavigationConfig.expenseEntriesRoute;

  final bool hasConfiguredBaseUrl =
      (await getPreferredBaseUrl())?.isNotEmpty ?? false;
  final bool goingSetup = location == setupPath;
  final bool goingLogin = location == loginPath;
  final bool goingLoginWithEmailLink = location == loginWithEmailLinkPath;
  final bool goingForgotPassword = location == forgotPasswordPath;
  final bool goingAuthGate = location == authGatePath;

  if (!hasConfiguredBaseUrl) {
    return goingSetup ? null : setupPath;
  }

  if (authState.status == AuthStatus.initial ||
      authState.status == AuthStatus.loading) {
    return goingAuthGate ? null : authGatePath;
  }

  final bool authenticated = authState.status == AuthStatus.authenticated;
  if (authenticated) {
    final session = authState.session ?? await getStoredSession();
    if (session == null) {
      setUnauthenticated(message: 'Session expired. Please log in again.');
      return goingLogin ? null : loginPath;
    }

    if (goingLogin ||
        goingLoginWithEmailLink ||
        goingSetup ||
        goingAuthGate ||
        goingForgotPassword) {
      return firstAllowedHome(session);
    }

    final bool canReadExpenseEntries = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.read,
    );
    final bool canCreateExpenseEntries = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.create,
    );
    if (location == expensesPath &&
        !canCreateExpenseEntries &&
        canReadExpenseEntries) {
      return expenseEntriesPath;
    }
    if (RegExp(r'^/expenses/[^/]+/edit$').hasMatch(location) &&
        !AppPermissionResolver.can(
          session,
          AppModule.expenseEntries,
          PermissionAction.write,
        ) &&
        canReadExpenseEntries) {
      return location.replaceFirst(RegExp(r'/edit$'), '');
    }

    if (!canAccessLocation(session, location)) {
      return firstAllowedHome(session);
    }

    return null;
  }

  if (goingSetup) {
    return loginPath;
  }

  return (goingLogin || goingLoginWithEmailLink || goingForgotPassword)
      ? null
      : loginPath;
}

String? resolveSalesInvoiceCreateRedirect(
  Object? extra, {
  required String posPath,
}) {
  if (extra is String && extra.trim().isNotEmpty) {
    return null;
  }
  if (extra is Map) {
    final String amendedFromInvoiceId =
        extra['amendedFromInvoiceId']?.toString().trim() ?? '';
    final String returnAgainstInvoiceId =
        extra['returnAgainstInvoiceId']?.toString().trim() ?? '';
    if (amendedFromInvoiceId.isNotEmpty || returnAgainstInvoiceId.isNotEmpty) {
      return null;
    }
  }
  return posPath;
}

Widget buildReportPageForSlug(String slug) {
  switch (slug) {
    case 'available-batch-report':
      return const AvailableBatchReportPage();
    case 'bcn-payment-ledger':
      return const BcnPaymentLedgerReportPage();
    default:
      final AppReportDefinition? definition = AppReportCatalog.bySlug(slug);
      if (definition == null) {
        return const ReportCatalogPage();
      }
      return FrappeReportPage(definition: definition);
  }
}

final routerRefreshNotifierProvider = Provider<RouterRefreshNotifier>((
  Ref ref,
) {
  final RouterRefreshNotifier notifier = RouterRefreshNotifier();
  ref.listen<AuthState>(authControllerProvider, (
    AuthState? previous,
    AuthState next,
  ) {
    notifier.notify();
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

final appRouterProvider = Provider<GoRouter>((Ref ref) {
  final RouterRefreshNotifier refreshNotifier = ref.watch(
    routerRefreshNotifierProvider,
  );
  const String authGatePath = AppNavigationConfig.authGateRoute;
  const String rootPath = '/';
  const String setupPath = '/setup';
  const String loginPath = '/login';
  const String loginWithEmailLinkPath = '/login-email-link';
  const String forgotPasswordPath = '/forgot-password';
  const String itemsPath = AppNavigationConfig.itemsRoute;
  const String itemGroupsPath = AppNavigationConfig.itemGroupsRoute;
  const String brandsPath = AppNavigationConfig.brandsRoute;
  const String batchesPath = AppNavigationConfig.batchesRoute;
  const String warehousesPath = AppNavigationConfig.warehousesRoute;
  const String territoriesPath = AppNavigationConfig.territoriesRoute;
  const String suppliersPath = AppNavigationConfig.suppliersRoute;
  const String purchaseInvoicesPath = AppNavigationConfig.purchaseInvoicesRoute;
  const String modeOfPaymentsPath = AppNavigationConfig.modeOfPaymentsRoute;
  const String posPath = AppNavigationConfig.posRoute;
  const String posCartPath = AppNavigationConfig.posCartRoute;
  const String popPath = AppNavigationConfig.popRoute;
  const String popCartPath = AppNavigationConfig.popCartRoute;
  const String profilePath = AppNavigationConfig.profileRoute;
  const String customersPath = AppNavigationConfig.customersRoute;
  const String salesInvoicesPath = AppNavigationConfig.salesInvoicesRoute;
  const String itemPricesPath = AppNavigationConfig.itemPricesRoute;
  const String stockBalancesPath = AppNavigationConfig.stockBalancesRoute;
  const String stockTakingPath = AppNavigationConfig.stockTakingRoute;
  const String expensesPath = AppNavigationConfig.expensesRoute;
  const String expenseTypesPath = AppNavigationConfig.expenseTypesRoute;
  const String expenseEntriesPath = AppNavigationConfig.expenseEntriesRoute;
  const String printerSetupPath = AppNavigationConfig.printerSetupRoute;
  const String standaloneReceiptPath =
      AppNavigationConfig.standaloneReceiptRoute;
  const String saleOrdersPath = AppNavigationConfig.saleOrdersRoute;
  const String themeStudioPath = AppNavigationConfig.themeStudioRoute;
  const String reportsPath = AppNavigationConfig.reportsRoute;
  const String availableBatchReportPath =
      AppNavigationConfig.availableBatchReportRoute;
  const String bcnPaymentLedgerPath = AppNavigationConfig.bcnPaymentLedgerRoute;
  const String bcnSalesAnalysisByQtyPath =
      AppNavigationConfig.bcnSalesAnalysisByQtyRoute;
  const String bcnSalesSummaryByItemPath =
      AppNavigationConfig.bcnSalesSummaryByItemRoute;
  const String bcnSalesSummaryV2Path =
      AppNavigationConfig.bcnSalesSummaryV2Route;
  const String bcnStockBalanceWithPricesPath =
      AppNavigationConfig.bcnStockBalanceWithPricesRoute;
  const String bcnSalesTotalByCustomerWithInvoicePath =
      AppNavigationConfig.bcnSalesTotalByCustomerWithInvoiceRoute;
  return GoRouter(
    initialLocation: authGatePath,
    refreshListenable: refreshNotifier,
    redirect: (BuildContext context, GoRouterState state) async {
      final AuthState authState = ref.read(authControllerProvider);
      final SecureStorageService secureStorageService = ref.read(
        secureStorageServiceProvider,
      );
      return resolveAppRedirect(
        authState: authState,
        location: state.matchedLocation,
        getPreferredBaseUrl: secureStorageService.getPreferredBaseUrl,
        getStoredSession: secureStorageService.getSession,
        firstAllowedHome: RoleNavigationPolicy.firstAllowedHome,
        canAccessLocation: AppPermissionResolver.canAccessLocation,
        setUnauthenticated: ({String? message}) => ref
            .read(authControllerProvider.notifier)
            .setUnauthenticated(message: message),
      );
    },
    routes: <RouteBase>[
      GoRoute(
        path: rootPath,
        redirect: (BuildContext context, GoRouterState state) => authGatePath,
      ),
      GoRoute(
        path: authGatePath,
        builder: (BuildContext context, GoRouterState state) =>
            const AuthGatePage(),
      ),
      GoRoute(
        path: setupPath,
        builder: (BuildContext context, GoRouterState state) =>
            const ServerSetupPage(),
      ),
      GoRoute(
        path: loginPath,
        builder: (BuildContext context, GoRouterState state) =>
            const LoginPage(),
      ),
      GoRoute(
        path: loginWithEmailLinkPath,
        builder: (BuildContext context, GoRouterState state) =>
            LoginWithEmailLinkPage(
              initialEmail: state.uri.queryParameters['email'],
            ),
      ),
      GoRoute(
        path: forgotPasswordPath,
        builder: (BuildContext context, GoRouterState state) =>
            const ForgotPasswordPage(),
      ),
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) {
          return AppShellPage(child: child);
        },
        routes: <RouteBase>[
          GoRoute(
            path: posPath,
            builder: (BuildContext context, GoRouterState state) {
              final Object? extra = state.extra;
              final String? returnAgainstInvoiceId = extra is Map
                  ? extra['returnAgainstInvoiceId']?.toString()
                  : null;
              return PosPage(returnAgainstInvoiceId: returnAgainstInvoiceId);
            },
          ),
          GoRoute(
            path: posCartPath,
            builder: (BuildContext context, GoRouterState state) {
              final Object? extra = state.extra;
              final String? returnAgainstInvoiceId = extra is Map
                  ? extra['returnAgainstInvoiceId']?.toString()
                  : null;
              return PosCartPage(
                returnAgainstInvoiceId: returnAgainstInvoiceId,
              );
            },
          ),
          GoRoute(
            path: popPath,
            builder: (BuildContext context, GoRouterState state) =>
                const PopPage(),
          ),
          GoRoute(
            path: popCartPath,
            builder: (BuildContext context, GoRouterState state) =>
                const PopCartPage(),
          ),
          GoRoute(
            path: itemsPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ItemListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const ItemFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id']!;
                  return ItemDetailPage(itemId: id);
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id']!;
                      return ItemFormPage(itemId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: itemGroupsPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ItemGroupListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const ItemGroupFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return ItemGroupDetailPage(
                    itemGroupId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return ItemGroupFormPage(
                        itemGroupId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: brandsPath,
            builder: (BuildContext context, GoRouterState state) =>
                const BrandListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const BrandFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return BrandDetailPage(brandId: Uri.decodeComponent(id));
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return BrandFormPage(brandId: Uri.decodeComponent(id));
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: batchesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const BatchListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const BatchFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return BatchDetailPage(batchId: Uri.decodeComponent(id));
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return BatchFormPage(batchId: Uri.decodeComponent(id));
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: warehousesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const WarehouseListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const WarehouseFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return WarehouseDetailPage(
                    warehouseId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return WarehouseFormPage(
                        warehouseId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: territoriesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const TerritoryListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const TerritoryFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return TerritoryDetailPage(
                    territoryId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return TerritoryFormPage(
                        territoryId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: suppliersPath,
            builder: (BuildContext context, GoRouterState state) =>
                const SupplierListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const SupplierFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return SupplierDetailPage(
                    supplierId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return SupplierFormPage(
                        supplierId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: purchaseInvoicesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const PurchaseInvoiceListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) {
                  final Object? extra = state.extra;
                  final Map<String, String> extraMap =
                      extra is Map<String, String>
                      ? extra
                      : extra is Map
                      ? extra.map(
                          (dynamic key, dynamic value) =>
                              MapEntry(key.toString(), value.toString()),
                        )
                      : const <String, String>{};
                  final String? amendedFromInvoiceId = extra is String
                      ? extra
                      : extraMap['amendedFromInvoiceId'];
                  final String? returnAgainstInvoiceId =
                      extraMap['returnAgainstInvoiceId'];
                  return PurchaseInvoiceFormPage(
                    amendedFromInvoiceId: amendedFromInvoiceId,
                    returnAgainstInvoiceId: returnAgainstInvoiceId,
                  );
                },
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return PurchaseInvoiceDetailPage(
                    purchaseInvoiceId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return PurchaseInvoiceFormPage(
                        purchaseInvoiceId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: modeOfPaymentsPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ModeOfPaymentListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const ModeOfPaymentFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return ModeOfPaymentDetailPage(
                    modeOfPaymentId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return ModeOfPaymentFormPage(
                        modeOfPaymentId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: profilePath,
            builder: (BuildContext context, GoRouterState state) {
              final AuthState authState = ref.read(authControllerProvider);
              final String username = authState.session?.username.trim() ?? '';
              if (username.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              return UserDetailPage(userId: username, isProfileMode: true);
            },
            routes: <RouteBase>[
              GoRoute(
                path: 'edit',
                builder: (BuildContext context, GoRouterState state) {
                  final AuthState authState = ref.read(authControllerProvider);
                  final String username =
                      authState.session?.username.trim() ?? '';
                  if (username.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return UserFormPage(userId: username, isProfileMode: true);
                },
              ),
            ],
          ),
          GoRoute(
            path: customersPath,
            builder: (BuildContext context, GoRouterState state) =>
                const CustomerListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const CustomerFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return CustomerDetailPage(
                    customerId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return CustomerFormPage(
                        customerId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: salesInvoicesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const SalesInvoiceListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                redirect: (BuildContext context, GoRouterState state) =>
                    resolveSalesInvoiceCreateRedirect(
                      state.extra,
                      posPath: posPath,
                    ),
                builder: (BuildContext context, GoRouterState state) {
                  final Object? extra = state.extra;
                  final Map<String, String> extraMap =
                      extra is Map<String, String>
                      ? extra
                      : extra is Map
                      ? extra.map(
                          (dynamic key, dynamic value) =>
                              MapEntry(key.toString(), value.toString()),
                        )
                      : const <String, String>{};
                  final String? amendedFromInvoiceId = extra is String
                      ? extra
                      : extraMap['amendedFromInvoiceId'];
                  final String? returnAgainstInvoiceId =
                      extraMap['returnAgainstInvoiceId'];
                  return SalesInvoiceFormPage(
                    amendedFromInvoiceId: amendedFromInvoiceId,
                    returnAgainstInvoiceId: returnAgainstInvoiceId,
                  );
                },
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return SalesInvoiceDetailPage(
                    salesInvoiceId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return SalesInvoiceFormPage(
                        salesInvoiceId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: itemPricesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ItemPriceListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const ItemPriceFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return ItemPriceDetailPage(
                    itemPriceId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return ItemPriceFormPage(
                        itemPriceId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: stockBalancesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const StockBalanceListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                redirect: (BuildContext context, GoRouterState state) =>
                    stockBalancesPath,
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return StockBalanceDetailPage(
                    stockBalanceId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    redirect: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return '$stockBalancesPath/${Uri.encodeComponent(Uri.decodeComponent(id))}';
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: stockTakingPath,
            builder: (BuildContext context, GoRouterState state) =>
                const StockTakingListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const StockTakingFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return StockTakingDetailPage(
                    stockTakingId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return StockTakingFormPage(
                        stockTakingId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: expensesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ExpenseEntryFormPage(),
            routes: <RouteBase>[
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  final Map<String, dynamic>? initialDocument =
                      state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : null;
                  return ExpenseEntryFormPage(
                    expenseEntryId: Uri.decodeComponent(id),
                    readOnly: true,
                    initialDocument: initialDocument,
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    builder: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return ExpenseEntryFormPage(
                        expenseEntryId: Uri.decodeComponent(id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: expenseTypesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ExpenseTypesPage(),
            routes: <RouteBase>[
              GoRoute(
                path: ':id',
                redirect: (BuildContext context, GoRouterState state) =>
                    expenseTypesPath,
              ),
            ],
          ),
          GoRoute(
            path: expenseEntriesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ExpenseEntriesPage(),
            routes: <RouteBase>[
              GoRoute(
                path: ':id',
                redirect: (BuildContext context, GoRouterState state) =>
                    expenseEntriesPath,
              ),
            ],
          ),
          GoRoute(
            path: printerSetupPath,
            builder: (BuildContext context, GoRouterState state) =>
                const PrinterSetupPage(),
          ),
          GoRoute(
            path: standaloneReceiptPath,
            builder: (BuildContext context, GoRouterState state) =>
                const StandaloneReceiptFormPage(),
          ),
          GoRoute(
            path: saleOrdersPath,
            builder: (BuildContext context, GoRouterState state) =>
                const SaleOrderListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'create',
                builder: (BuildContext context, GoRouterState state) =>
                    const SaleOrderPage(),
              ),
            ],
          ),
          GoRoute(
            path: themeStudioPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ThemeCustomizationPage(),
          ),
          GoRoute(
            path: reportsPath,
            builder: (BuildContext context, GoRouterState state) =>
                const ReportCatalogPage(),
            routes: <RouteBase>[
              GoRoute(
                path: ':slug',
                builder: (BuildContext context, GoRouterState state) {
                  final String slug = state.pathParameters['slug'] ?? '';
                  return buildReportPageForSlug(slug);
                },
              ),
            ],
          ),
          GoRoute(
            path: availableBatchReportPath,
            builder: (BuildContext context, GoRouterState state) =>
                const AvailableBatchReportPage(),
          ),
          GoRoute(
            path: bcnPaymentLedgerPath,
            builder: (BuildContext context, GoRouterState state) =>
                const BcnPaymentLedgerReportPage(),
          ),
          GoRoute(
            path: bcnSalesAnalysisByQtyPath,
            builder: (BuildContext context, GoRouterState state) =>
                FrappeReportPage(
                  definition: AppReportCatalog.bySlug(
                    'bcn-sales-analysis-by-qty',
                  )!,
                ),
          ),
          GoRoute(
            path: bcnSalesSummaryByItemPath,
            builder: (BuildContext context, GoRouterState state) =>
                FrappeReportPage(
                  definition: AppReportCatalog.bySlug(
                    'bcn-sales-summary-by-item',
                  )!,
                ),
          ),
          GoRoute(
            path: bcnSalesSummaryV2Path,
            builder: (BuildContext context, GoRouterState state) =>
                FrappeReportPage(
                  definition: AppReportCatalog.bySlug('bcn-sales-summary-v2')!,
                ),
          ),
          GoRoute(
            path: bcnStockBalanceWithPricesPath,
            builder: (BuildContext context, GoRouterState state) =>
                FrappeReportPage(
                  definition: AppReportCatalog.bySlug(
                    'bcn-stock-balance-with-prices',
                  )!,
                ),
          ),
          GoRoute(
            path: bcnSalesTotalByCustomerWithInvoicePath,
            builder: (BuildContext context, GoRouterState state) =>
                FrappeReportPage(
                  definition: AppReportCatalog.bySlug(
                    'bcn-sales-total-by-customer-with-invoice',
                  )!,
                ),
          ),
        ],
      ),
    ],
  );
});

class RouterRefreshNotifier extends ChangeNotifier {
  void notify() {
    notifyListeners();
  }
}
