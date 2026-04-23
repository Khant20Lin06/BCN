import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/features/items/data/datasources/item_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/items/data/dtos/item_dto.dart';
import 'package:frappe_mobile_item_app/features/items/data/mappers/item_mapper.dart';
import 'package:frappe_mobile_item_app/features/items/domain/entities/item_entity.dart';
import 'package:frappe_mobile_item_app/features/items/domain/value_objects/item_query.dart';
import 'package:frappe_mobile_item_app/features/pos/data/datasources/pos_catalog_remote_ds.dart';
import 'package:frappe_mobile_item_app/features/pos/data/datasources/pos_local_ds.dart';
import 'package:frappe_mobile_item_app/features/pos/data/repositories/pos_catalog_repository_impl.dart';

class _MockPosCatalogRemoteDataSource extends Mock
    implements PosCatalogRemoteDataSource {}

class _MockPosLocalDataSource extends Mock implements PosLocalDataSource {}

void main() {
  late _MockPosCatalogRemoteDataSource remoteDataSource;
  late _MockPosLocalDataSource localDataSource;
  late PosCatalogRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(const ItemQuery());
    registerFallbackValue(const <ItemEntity>[]);
  });

  setUp(() {
    remoteDataSource = _MockPosCatalogRemoteDataSource();
    localDataSource = _MockPosLocalDataSource();
    repository = PosCatalogRepositoryImpl(
      remoteDataSource: remoteDataSource,
      localDataSource: localDataSource,
      mapper: const ItemMapper(),
    );
  });

  test(
    'uses remote page metadata for POS infinite-scroll pagination',
    () async {
      const ItemQuery query = ItemQuery(offset: 0, limit: 20);
      const ItemDto dto = ItemDto(
        id: 'ITEM-001',
        itemCode: 'ITEM-001',
        itemName: 'Warehouse Item',
        itemGroup: 'Products',
        stockUom: 'Nos',
        actualQty: 3,
        openingStock: 3,
        maintainStock: 1,
      );

      when(
        () => remoteDataSource.fetchItemsPage(
          query,
          priceList: 'Retail Selling',
          warehouse: 'Stores - BT',
        ),
      ).thenAnswer(
        (_) async => const ItemRemotePageResult(
          items: <ItemDto>[dto],
          hasMore: true,
          nextOffset: 20,
        ),
      );
      when(
        () => localDataSource.saveCachedPosCatalogPage(
          query: query,
          items: any(named: 'items'),
          priceList: 'Retail Selling',
          warehouse: 'Stores - BT',
        ),
      ).thenAnswer((_) async {});

      final result = await repository.getItems(
        query,
        priceList: 'Retail Selling',
        warehouse: 'Stores - BT',
      );

      expect(result.isRight, isTrue);
      final paginated = result.rightOrNull!;
      expect(paginated.items, hasLength(1));
      expect(paginated.items.single.id, 'ITEM-001');
      expect(paginated.hasMore, isTrue);
      expect(paginated.nextOffset, 20);
    },
  );
}
