import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_file_upload_service.dart';
import '../../../../core/settings/stock_settings_remote_ds.dart';
import '../../../../core/utils/either.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/create_item_input.dart';
import '../../domain/entities/item_uom_row.dart';
import '../../domain/entities/update_item_input.dart';
import '../../domain/usecases/create_item_usecase.dart';
import '../../domain/usecases/get_brands_usecase.dart';
import '../../domain/usecases/get_item_detail_usecase.dart';
import '../../domain/usecases/get_item_groups_usecase.dart';
import '../../domain/usecases/get_uoms_usecase.dart';
import '../../domain/usecases/update_item_usecase.dart';
import '../state/item_form_state.dart';
import 'items_controller.dart';

final createItemUseCaseProvider = Provider<CreateItemUseCase>((Ref ref) {
  return CreateItemUseCase(ref.watch(itemRepositoryProvider));
});

final itemFormControllerProvider =
    StateNotifierProvider.autoDispose<ItemFormController, ItemFormState>((
      Ref ref,
    ) {
      final String username =
          ref.watch(authControllerProvider).session?.username.trim() ?? '';
      final PosProfilesController posProfilesController = ref.watch(
        posProfilesControllerProvider.notifier,
      );
      return ItemFormController(
        getItemGroupsUseCase: ref.watch(getItemGroupsUseCaseProvider),
        getBrandsUseCase: ref.watch(getBrandsUseCaseProvider),
        getUomsUseCase: ref.watch(getUomsUseCaseProvider),
        getItemDetailUseCase: ref.watch(getItemDetailUseCaseProvider),
        createItemUseCase: ref.watch(createItemUseCaseProvider),
        updateItemUseCase: ref.watch(updateItemUseCaseProvider),
        apiClient: ref.watch(frappeApiClientProvider),
        stockSettingsRemoteDataSource: StockSettingsRemoteDataSource(
          ref.watch(frappeApiClientProvider),
          logger: ref.watch(appLoggerProvider),
        ),
        fetchDefaultPosProfileStockUom: () async {
          if (username.isEmpty) {
            return null;
          }
          final profile = await posProfilesController.getDefaultPosProfileForUser(
            username,
          );
          final String normalized = profile?.defaultStockUom.trim() ?? '';
          return normalized.isEmpty ? null : normalized;
        },
        logger: ref.watch(appLoggerProvider),
        fileUploadService: FrappeFileUploadService(
          ref.watch(frappeApiClientProvider),
        ),
      );
    });

class ItemFormController extends StateNotifier<ItemFormState> {
  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  ItemFormController({
    required GetItemGroupsUseCase getItemGroupsUseCase,
    required GetBrandsUseCase getBrandsUseCase,
    required GetUomsUseCase getUomsUseCase,
    required GetItemDetailUseCase getItemDetailUseCase,
    required CreateItemUseCase createItemUseCase,
    required UpdateItemUseCase updateItemUseCase,
    required FrappeApiClient apiClient,
    required StockSettingsRemoteDataSource stockSettingsRemoteDataSource,
    Future<String?> Function()? fetchDefaultPosProfileStockUom,
    Talker? logger,
    required FrappeFileUploadService fileUploadService,
  }) : _getItemGroupsUseCase = getItemGroupsUseCase,
       _getBrandsUseCase = getBrandsUseCase,
       _getUomsUseCase = getUomsUseCase,
       _getItemDetailUseCase = getItemDetailUseCase,
       _createItemUseCase = createItemUseCase,
       _updateItemUseCase = updateItemUseCase,
       _apiClient = apiClient,
       _stockSettingsRemoteDataSource = stockSettingsRemoteDataSource,
       _fetchDefaultPosProfileStockUom = fetchDefaultPosProfileStockUom,
       _logger = logger,
       _fileUploadService = fileUploadService,
       super(const ItemFormState.initial());

  final GetItemGroupsUseCase _getItemGroupsUseCase;
  final GetBrandsUseCase _getBrandsUseCase;
  final GetUomsUseCase _getUomsUseCase;
  final GetItemDetailUseCase _getItemDetailUseCase;
  final CreateItemUseCase _createItemUseCase;
  final UpdateItemUseCase _updateItemUseCase;
  final FrappeApiClient _apiClient;
  final StockSettingsRemoteDataSource _stockSettingsRemoteDataSource;
  final Future<String?> Function()? _fetchDefaultPosProfileStockUom;
  final Talker? _logger;
  final FrappeFileUploadService _fileUploadService;

  Future<Either<Failure, String>> uploadItemImage({
    required String filePath,
    String? itemId,
  }) async {
    try {
      final bool canAttachToExistingDoc =
          itemId != null && itemId.trim().isNotEmpty;
      final String fileUrl = await _fileUploadService.uploadImage(
        filePath: filePath,
        doctype: canAttachToExistingDoc ? 'Item' : null,
        docname: canAttachToExistingDoc ? itemId : null,
        fieldname: canAttachToExistingDoc ? 'image' : null,
      );
      return Right<Failure, String>(fileUrl);
    } catch (error) {
      return Left<Failure, String>(mapExceptionToFailure(error));
    }
  }

  Future<void> initialize({String? itemId}) async {
    state = state.copyWith(status: ItemFormStatus.loading, errorMessage: null);

    final groupsResult = await _getItemGroupsUseCase.execute();
    final brandsResult = await _getBrandsUseCase.execute();
    final uomsResult = await _getUomsUseCase.execute();
    final String? defaultStockUom = await _resolveDefaultStockUom();

    List<String> groups = const <String>[];
    List<String> brands = const <String>[];
    List<String> uoms = const <String>[];
    String? error;

    groupsResult.fold(
      (Failure failure) => error = failure.message,
      (value) => groups = value,
    );
    brandsResult.fold((_) {}, (value) => brands = value);
    uomsResult.fold(
      (Failure failure) => error = failure.message,
      (value) => uoms = _mergeDefaultStockUom(
        value,
        defaultStockUom: defaultStockUom,
      ),
    );

    if (itemId != null) {
      final detailResult = await _getItemDetailUseCase.execute(itemId);
      state = detailResult.fold(
        (Failure failure) => state.copyWith(
          status: ItemFormStatus.error,
          errorMessage: failure.message,
        ),
        (item) => state.copyWith(
          status: error == null ? ItemFormStatus.ready : ItemFormStatus.error,
          item: item,
          itemGroups: groups,
          brands: brands,
          uoms: uoms,
          defaultStockUom: defaultStockUom,
          errorMessage: error,
        ),
      );
      return;
    }

    state = state.copyWith(
      status: error == null ? ItemFormStatus.ready : ItemFormStatus.error,
      itemGroups: groups,
      brands: brands,
      uoms: uoms,
      defaultStockUom: defaultStockUom,
      errorMessage: error,
    );
    appTraceInfo(
      _logger,
      AppTraceDomain.item,
      stage: 'item_form_initialize_ready',
      details: <String, dynamic>{
        'itemId': itemId ?? '',
        'defaultStockUom': defaultStockUom ?? '',
        'uomsCount': uoms.length,
      },
    );
  }

  List<String> _mergeDefaultStockUom(
    List<String> uoms, {
    required String? defaultStockUom,
  }) {
    final String normalizedDefault = (defaultStockUom ?? '').trim();
    if (normalizedDefault.isEmpty) {
      return uoms;
    }

    final bool alreadyPresent = uoms.any(
      (String uom) => uom.trim().toLowerCase() == normalizedDefault.toLowerCase(),
    );
    if (alreadyPresent) {
      return uoms;
    }

    return <String>[...uoms, normalizedDefault];
  }

  Future<String?> _resolveDefaultStockUom() async {
    try {
      final String normalizedPosProfileUom =
          (await _fetchDefaultPosProfileStockUom?.call() ?? '').trim();
      appTraceInfo(
        _logger,
        AppTraceDomain.item,
        stage: 'item_form_default_uom_pos_profile_checked',
        details: <String, dynamic>{
          'value': normalizedPosProfileUom,
          'isEmpty': normalizedPosProfileUom.isEmpty,
        },
      );
      if (normalizedPosProfileUom.isNotEmpty) {
        appTraceInfo(
          _logger,
          AppTraceDomain.item,
          stage: 'item_form_default_uom_resolved',
          details: const <String, dynamic>{'source': 'pos_profile'},
        );
        return normalizedPosProfileUom;
      }
    } catch (error) {
      appTraceWarning(
        _logger,
        AppTraceDomain.item,
        stage: 'item_form_default_uom_pos_profile_failed',
        details: <String, dynamic>{'error': error.toString()},
      );
      // Fall back to Stock Settings when POS profile lookup is unavailable.
    }

    final String? stockSettingsUom = await _stockSettingsRemoteDataSource
        .fetchDefaultStockUom();
    appTraceInfo(
      _logger,
      AppTraceDomain.item,
      stage: 'item_form_default_uom_stock_settings_checked',
      details: <String, dynamic>{
        'value': stockSettingsUom ?? '',
        'isEmpty': (stockSettingsUom ?? '').trim().isEmpty,
      },
    );
    appTraceInfo(
      _logger,
      AppTraceDomain.item,
      stage: 'item_form_default_uom_resolved',
      details: <String, dynamic>{
        'source': (stockSettingsUom ?? '').trim().isEmpty
            ? 'none'
            : 'stock_settings',
      },
    );
    return stockSettingsUom;
  }

  Future<List<String>> fetchInitialBrandOptions({int limit = 20}) async {
    final Map<String, dynamic> json = await _apiClient.get(
      ApiConstants.brandPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'brand']),
        'order_by': 'brand asc',
        'limit_page_length': limit.clamp(1, 100),
      },
    );
    return _mapBrandOptionsFromRows(
      (json['data'] as List<dynamic>?) ?? const <dynamic>[],
    );
  }

  Future<List<String>> fetchBrandOptions({String query = ''}) async {
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return fetchInitialBrandOptions();
    }

    final Map<String, dynamic> json = await _apiClient.get(
      _searchLinkPath,
      queryParameters: <String, dynamic>{
        'doctype': 'Brand',
        'txt': normalizedQuery,
        'page_length': 20,
        'reference_doctype': 'Item',
        'ignore_user_permissions': 0,
      },
    );

    final List<String> identifiers = _parseSearchLinkValues(json);
    if (identifiers.isEmpty) {
      return const <String>[];
    }

    final Map<String, dynamic> brandsJson = await _apiClient.get(
      ApiConstants.brandPath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'brand']),
        'or_filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Brand', 'name', 'in', identifiers],
          <dynamic>['Brand', 'brand', 'in', identifiers],
        ]),
        'limit_page_length': identifiers.length * 2,
        'order_by': 'modified desc',
      },
    );

    final List<String> resolved = _mapBrandOptionsFromRows(
      (brandsJson['data'] as List<dynamic>?) ?? const <dynamic>[],
    );
    if (resolved.isNotEmpty) {
      return resolved;
    }

    return identifiers;
  }

  List<String> _parseSearchLinkValues(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> values = <String>{};

    for (final dynamic row in raw) {
      String value = '';
      if (row is Map<String, dynamic>) {
        value = (row['value'] as String? ?? row['name'] as String? ?? '').trim();
      } else if (row is List && row.isNotEmpty) {
        value = '${row.first}'.trim();
      }
      if (value.isNotEmpty) {
        values.add(value);
      }
    }

    return values.toList(growable: false);
  }

  List<String> _mapBrandOptionsFromRows(List<dynamic> raw) {
    final Set<String> options = <String>{};
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final String name = (row['name'] as String? ?? '').trim();
      final String brand = (row['brand'] as String? ?? '').trim();
      final String value = brand.isNotEmpty ? brand : name;
      if (value.isNotEmpty) {
        options.add(value);
      }
    }

    final List<String> sorted = options.toList(growable: false);
    sorted.sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sorted;
  }

  Future<Failure?> submitCreate({
    required String? itemCode,
    required String itemName,
    required String itemGroup,
    required String? brand,
    required String stockUom,
    required String? barcode,
    required String? image,
    required String? description,
    required bool disabled,
    required bool hasVariants,
    required bool maintainStock,
    required bool hasBatchNo,
    required bool createNewBatch,
    required bool hasSerialNo,
    required bool hasExpiryDate,
    required int? shelfLifeInDays,
    required List<ItemUomRow> uomRows,
    required double? openingStock,
    required double? valuationRate,
    required double? standardRate,
  }) async {
    state = state.copyWith(
      status: ItemFormStatus.submitting,
      errorMessage: null,
    );

    final result = await _createItemUseCase.execute(
      CreateItemInput(
        itemCode: (itemCode ?? '').trim().isEmpty ? null : itemCode!.trim(),
        itemName: itemName,
        itemGroup: itemGroup,
        brand: brand,
        stockUom: stockUom,
        barcode: barcode,
        image: image,
        description: description,
        disabled: disabled,
        hasVariants: hasVariants,
        maintainStock: maintainStock,
        hasBatchNo: hasBatchNo,
        createNewBatch: createNewBatch,
        hasSerialNo: hasSerialNo,
        hasExpiryDate: hasExpiryDate,
        shelfLifeInDays: shelfLifeInDays,
        uomRows: uomRows,
        openingStock: openingStock,
        valuationRate: valuationRate,
        standardRate: standardRate,
      ),
    );

    return result.fold(
      (Failure failure) {
        state = state.copyWith(
          status: ItemFormStatus.ready,
          errorMessage: null,
        );
        return failure;
      },
      (_) {
        state = state.copyWith(
          status: ItemFormStatus.success,
          errorMessage: null,
        );
        return null;
      },
    );
  }

  Future<Failure?> submitUpdate({
    required String id,
    required String itemName,
    required String itemGroup,
    required String? brand,
    required String stockUom,
    required String? barcode,
    required String? image,
    required String? description,
    required bool disabled,
    required bool hasVariants,
    required bool maintainStock,
    required bool hasBatchNo,
    required bool createNewBatch,
    required bool hasSerialNo,
    required bool hasExpiryDate,
    required int? shelfLifeInDays,
    required List<ItemUomRow> uomRows,
    required double? openingStock,
    required double? valuationRate,
    required double? standardRate,
  }) async {
    state = state.copyWith(
      status: ItemFormStatus.submitting,
      errorMessage: null,
    );

    final result = await _updateItemUseCase.execute(
      id,
      UpdateItemInput(
        itemName: itemName,
        itemGroup: itemGroup,
        brand: brand,
        stockUom: stockUom,
        barcode: barcode,
        image: image,
        description: description,
        disabled: disabled,
        hasVariants: hasVariants,
        maintainStock: maintainStock,
        hasBatchNo: hasBatchNo,
        createNewBatch: createNewBatch,
        hasSerialNo: hasSerialNo,
        hasExpiryDate: hasExpiryDate,
        shelfLifeInDays: shelfLifeInDays,
        uomRows: uomRows,
        openingStock: openingStock,
        valuationRate: valuationRate,
        standardRate: standardRate,
      ),
    );

    return result.fold(
      (Failure failure) {
        state = state.copyWith(
          status: ItemFormStatus.ready,
          errorMessage: null,
        );
        return failure;
      },
      (_) {
        state = state.copyWith(
          status: ItemFormStatus.success,
          errorMessage: null,
        );
        return null;
      },
    );
  }

  Future<Failure?> persistScannedBarcode({
    required String id,
    required String barcode,
  }) async {
    final item = state.item;
    if (item == null) {
      return const ValidationFailure(
        message: 'Load the item before saving a barcode.',
      );
    }

    state = state.copyWith(
      status: ItemFormStatus.submitting,
      errorMessage: null,
    );

    final result = await _updateItemUseCase.execute(
      id,
      UpdateItemInput(
        itemName: item.itemName,
        itemGroup: item.itemGroup,
        brand: item.brand,
        stockUom: item.stockUom,
        barcode: barcode.trim(),
        image: item.image,
        description: item.description,
        disabled: item.disabled,
        hasVariants: item.hasVariants,
        maintainStock: item.maintainStock,
        hasBatchNo: item.hasBatchNo,
        createNewBatch: item.createNewBatch,
        hasSerialNo: item.hasSerialNo,
        hasExpiryDate: item.hasExpiryDate,
        shelfLifeInDays: item.shelfLifeInDays,
        uomRows: item.uomRows,
        openingStock: item.openingStock,
        valuationRate: item.valuationRate,
        standardRate: item.standardRate,
      ),
    );

    return result.fold(
      (Failure failure) {
        state = state.copyWith(
          status: ItemFormStatus.ready,
          errorMessage: null,
        );
        return failure;
      },
      (updated) {
        state = state.copyWith(
          status: ItemFormStatus.ready,
          item: updated,
          errorMessage: null,
        );
        return null;
      },
    );
  }

}
