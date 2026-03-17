import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/pages/auth_gate_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/server_setup_page.dart';
import '../../features/auth/presentation/state/auth_state.dart';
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
import '../../features/warehouses/presentation/pages/warehouse_detail_page.dart';
import '../../features/warehouses/presentation/pages/warehouse_form_page.dart';
import '../../features/warehouses/presentation/pages/warehouse_list_page.dart';
import '../../features/shell/presentation/pages/app_shell_page.dart';
import '../../features/expenses/presentation/pages/expense_entry_form_page.dart';
import '../../features/expenses/presentation/pages/expense_types_page.dart';
import '../../features/expenses/presentation/pages/expense_entries_page.dart';
import '../../features/shell/presentation/pages/theme_customization_page.dart';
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
import '../../features/pos_profiles/presentation/pages/pos_profile_detail_page.dart';
import '../../features/pos_profiles/presentation/pages/pos_profile_list_page.dart';
import '../../features/sales_invoices/presentation/pages/sales_invoice_detail_page.dart';
import '../../features/sales_invoices/presentation/pages/sales_invoice_form_page.dart';
import '../../features/sales_invoices/presentation/pages/sales_invoice_list_page.dart';
import '../../features/item_prices/presentation/pages/item_price_detail_page.dart';
import '../../features/item_prices/presentation/pages/item_price_form_page.dart';
import '../../features/item_prices/presentation/pages/item_price_list_page.dart';
import '../../features/stock_balances/presentation/pages/stock_balance_detail_page.dart';
import '../../features/stock_balances/presentation/pages/stock_balance_list_page.dart';
import '../../features/users/presentation/pages/user_detail_page.dart';
import '../../features/users/presentation/pages/user_form_page.dart';
import '../../core/storage/secure_storage_service.dart';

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
  const String authGatePath = '/auth-gate';
  const String setupPath = '/setup';
  const String loginPath = '/login';
  const String forgotPasswordPath = '/forgot-password';
  const String itemsPath = '/items';
  const String itemGroupsPath = '/item-groups';
  const String brandsPath = '/brands';
  const String warehousesPath = '/warehouses';
  const String suppliersPath = '/suppliers';
  const String purchaseInvoicesPath = '/purchase-invoices';
  const String modeOfPaymentsPath = '/mode-of-payments';
  const String posProfilesPath = '/pos-profiles';
  const String profilePath = '/profile';
  const String customersPath = '/customers';
  const String salesInvoicesPath = '/sales-invoices';
  const String itemPricesPath = '/item-prices';
  const String stockBalancesPath = '/stock-balances';
  const String expensesPath = '/expenses';
  const String expenseTypesPath = '/expense-types';
  const String expenseEntriesPath = '/expense-entries';
  return GoRouter(
    initialLocation: authGatePath,
    refreshListenable: refreshNotifier,
    redirect: (BuildContext context, GoRouterState state) async {
      final AuthState authState = ref.read(authControllerProvider);
      final SecureStorageService secureStorageService = ref.read(
        secureStorageServiceProvider,
      );
      final String location = state.matchedLocation;
      final bool hasConfiguredBaseUrl =
          (await secureStorageService.getPreferredBaseUrl())?.isNotEmpty ??
          false;
      final bool goingSetup = location == setupPath;
      final bool goingLogin = location == loginPath;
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
        final session =
            authState.session ?? await secureStorageService.getSession();
        if (session == null) {
          ref
              .read(authControllerProvider.notifier)
              .setUnauthenticated(
                message: 'Session expired. Please log in again.',
              );
          return goingLogin ? null : loginPath;
        }

        if (goingLogin || goingSetup || goingAuthGate || goingForgotPassword) {
          return AppPermissionResolver.firstAllowedHome(session);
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

        if (!AppPermissionResolver.canAccessLocation(session, location)) {
          return AppPermissionResolver.firstAllowedHome(session);
        }

        return null;
      }

      if (goingSetup) {
        return loginPath;
      }

      return (goingLogin || goingForgotPassword) ? null : loginPath;
    },
    routes: <RouteBase>[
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
                  final String? amendedFromInvoiceId = extra is String
                      ? extra
                      : null;
                  return PurchaseInvoiceFormPage(
                    amendedFromInvoiceId: amendedFromInvoiceId,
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
            path: posProfilesPath,
            builder: (BuildContext context, GoRouterState state) =>
                const PosProfileListPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                redirect: (BuildContext context, GoRouterState state) =>
                    posProfilesPath,
              ),
              GoRoute(
                path: ':id',
                builder: (BuildContext context, GoRouterState state) {
                  final String id = state.pathParameters['id'] ?? '';
                  return PosProfileDetailPage(
                    posProfileId: Uri.decodeComponent(id),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    redirect: (BuildContext context, GoRouterState state) {
                      final String id = state.pathParameters['id'] ?? '';
                      return '$posProfilesPath/${Uri.encodeComponent(Uri.decodeComponent(id))}';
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
                builder: (BuildContext context, GoRouterState state) {
                  final Object? extra = state.extra;
                  final String? amendedFromInvoiceId = extra is String
                      ? extra
                      : null;
                  return SalesInvoiceFormPage(
                    amendedFromInvoiceId: amendedFromInvoiceId,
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
            path: 'reports',
            redirect: (BuildContext context, GoRouterState state) =>
                '/reports/theme',
          ),
          GoRoute(
            path: 'reports/theme',
            builder: (BuildContext context, GoRouterState state) =>
                const ThemeCustomizationPage(),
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
