import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/network/frappe_file_upload_service.dart';
import 'package:frappe_mobile_item_app/core/settings/stock_settings_remote_ds.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/create_item_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_brands_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_detail_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_item_groups_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/get_uoms_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/domain/usecases/update_item_usecase.dart';
import 'package:frappe_mobile_item_app/features/items/presentation/controllers/item_form_controller.dart';
import 'package:frappe_mobile_item_app/features/items/presentation/state/item_form_state.dart';

class _MockGetItemGroupsUseCase extends Mock implements GetItemGroupsUseCase {}

class _MockGetBrandsUseCase extends Mock implements GetBrandsUseCase {}

class _MockGetUomsUseCase extends Mock implements GetUomsUseCase {}

class _MockGetItemDetailUseCase extends Mock implements GetItemDetailUseCase {}

class _MockCreateItemUseCase extends Mock implements CreateItemUseCase {}

class _MockUpdateItemUseCase extends Mock implements UpdateItemUseCase {}

class _MockStockSettingsRemoteDataSource extends Mock
    implements StockSettingsRemoteDataSource {}

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockGetItemGroupsUseCase getItemGroupsUseCase;
  late _MockGetBrandsUseCase getBrandsUseCase;
  late _MockGetUomsUseCase getUomsUseCase;
  late _MockGetItemDetailUseCase getItemDetailUseCase;
  late _MockCreateItemUseCase createItemUseCase;
  late _MockUpdateItemUseCase updateItemUseCase;
  late _MockStockSettingsRemoteDataSource stockSettingsRemoteDataSource;
  late ItemFormController controller;

  setUp(() {
    getItemGroupsUseCase = _MockGetItemGroupsUseCase();
    getBrandsUseCase = _MockGetBrandsUseCase();
    getUomsUseCase = _MockGetUomsUseCase();
    getItemDetailUseCase = _MockGetItemDetailUseCase();
    createItemUseCase = _MockCreateItemUseCase();
    updateItemUseCase = _MockUpdateItemUseCase();
    stockSettingsRemoteDataSource = _MockStockSettingsRemoteDataSource();

    controller = ItemFormController(
      getItemGroupsUseCase: getItemGroupsUseCase,
      getBrandsUseCase: getBrandsUseCase,
      getUomsUseCase: getUomsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      createItemUseCase: createItemUseCase,
      updateItemUseCase: updateItemUseCase,
      apiClient: _MockFrappeApiClient(),
      stockSettingsRemoteDataSource: stockSettingsRemoteDataSource,
      fileUploadService: FrappeFileUploadService(_MockFrappeApiClient()),
    );
  });

  test('initialize loads Stock Settings default stock uom into create state', () async {
    when(
      () => getItemGroupsUseCase.execute(),
    ).thenAnswer((_) async => Right<Failure, List<String>>(<String>['Foods']));
    when(
      () => getBrandsUseCase.execute(),
    ).thenAnswer((_) async => Right<Failure, List<String>>(<String>['Generic']));
    when(
      () => getUomsUseCase.execute(),
    ).thenAnswer((_) async => Right<Failure, List<String>>(<String>['Nos']));
    when(
      () => stockSettingsRemoteDataSource.fetchDefaultStockUom(),
    ).thenAnswer((_) async => 'Kg');

    await controller.initialize();

    expect(controller.state.status, ItemFormStatus.ready);
    expect(controller.state.defaultStockUom, 'Kg');
    expect(controller.state.brands, contains('Generic'));
    expect(controller.state.uoms, contains('Kg'));
    expect(controller.state.uoms, contains('Nos'));
  });

  test('initialize prefers POS profile default stock uom over Stock Settings', () async {
    when(
      () => getItemGroupsUseCase.execute(),
    ).thenAnswer((_) async => Right<Failure, List<String>>(<String>['Foods']));
    when(
      () => getBrandsUseCase.execute(),
    ).thenAnswer((_) async => Right<Failure, List<String>>(<String>['Generic']));
    when(
      () => getUomsUseCase.execute(),
    ).thenAnswer((_) async => Right<Failure, List<String>>(<String>['Kg']));
    when(
      () => stockSettingsRemoteDataSource.fetchDefaultStockUom(),
    ).thenAnswer((_) async => 'Kg');

    controller = ItemFormController(
      getItemGroupsUseCase: getItemGroupsUseCase,
      getBrandsUseCase: getBrandsUseCase,
      getUomsUseCase: getUomsUseCase,
      getItemDetailUseCase: getItemDetailUseCase,
      createItemUseCase: createItemUseCase,
      updateItemUseCase: updateItemUseCase,
      apiClient: _MockFrappeApiClient(),
      stockSettingsRemoteDataSource: stockSettingsRemoteDataSource,
      fetchDefaultPosProfileStockUom: () async => 'Nos',
      fileUploadService: FrappeFileUploadService(_MockFrappeApiClient()),
    );

    await controller.initialize();

    expect(controller.state.status, ItemFormStatus.ready);
    expect(controller.state.defaultStockUom, 'Nos');
    expect(controller.state.uoms, contains('Nos'));
    expect(controller.state.uoms, contains('Kg'));
  });
}
