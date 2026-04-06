import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/frappe_file_upload_service.dart';
import '../../../../core/settings/stock_settings_remote_ds.dart';
import '../../../../core/utils/either.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/create_item_input.dart';
import '../../domain/entities/item_uom_row.dart';
import '../../domain/entities/update_item_input.dart';
import '../../domain/usecases/create_item_usecase.dart';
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
        getUomsUseCase: ref.watch(getUomsUseCaseProvider),
        getItemDetailUseCase: ref.watch(getItemDetailUseCaseProvider),
        createItemUseCase: ref.watch(createItemUseCaseProvider),
        updateItemUseCase: ref.watch(updateItemUseCaseProvider),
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
  ItemFormController({
    required GetItemGroupsUseCase getItemGroupsUseCase,
    required GetUomsUseCase getUomsUseCase,
    required GetItemDetailUseCase getItemDetailUseCase,
    required CreateItemUseCase createItemUseCase,
    required UpdateItemUseCase updateItemUseCase,
    required StockSettingsRemoteDataSource stockSettingsRemoteDataSource,
    Future<String?> Function()? fetchDefaultPosProfileStockUom,
    Talker? logger,
    required FrappeFileUploadService fileUploadService,
  }) : _getItemGroupsUseCase = getItemGroupsUseCase,
       _getUomsUseCase = getUomsUseCase,
       _getItemDetailUseCase = getItemDetailUseCase,
       _createItemUseCase = createItemUseCase,
       _updateItemUseCase = updateItemUseCase,
       _stockSettingsRemoteDataSource = stockSettingsRemoteDataSource,
       _fetchDefaultPosProfileStockUom = fetchDefaultPosProfileStockUom,
       _logger = logger,
       _fileUploadService = fileUploadService,
       super(const ItemFormState.initial());

  final GetItemGroupsUseCase _getItemGroupsUseCase;
  final GetUomsUseCase _getUomsUseCase;
  final GetItemDetailUseCase _getItemDetailUseCase;
  final CreateItemUseCase _createItemUseCase;
  final UpdateItemUseCase _updateItemUseCase;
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
    final uomsResult = await _getUomsUseCase.execute();
    final String? defaultStockUom = await _resolveDefaultStockUom();

    List<String> groups = const <String>[];
    List<String> uoms = const <String>[];
    String? error;

    groupsResult.fold(
      (Failure failure) => error = failure.message,
      (value) => groups = value,
    );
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

  Future<Failure?> submitCreate({
    required String? itemCode,
    required String itemName,
    required String itemGroup,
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
