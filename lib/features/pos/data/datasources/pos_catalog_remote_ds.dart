import '../../../items/data/datasources/item_remote_ds.dart';
import '../../../items/data/dtos/item_dto.dart';
import '../../../items/domain/value_objects/item_query.dart';

class PosCatalogRemoteDataSource {
  const PosCatalogRemoteDataSource({
    required ItemRemoteDataSource itemRemoteDataSource,
  }) : _itemRemoteDataSource = itemRemoteDataSource;

  final ItemRemoteDataSource _itemRemoteDataSource;

  Future<ItemRemotePageResult> fetchItemsPage(
    ItemQuery query, {
    String? priceList,
    String? warehouse,
  }) {
    return _itemRemoteDataSource.fetchItemsPageWithContext(
      query,
      priceList: priceList,
      warehouse: warehouse,
    );
  }

  Future<ItemDto> fetchItemDetail(
    String id, {
    String? priceList,
    String? warehouse,
  }) {
    return _itemRemoteDataSource.fetchItemDetailWithContext(
      id,
      priceList: priceList,
      warehouse: warehouse,
    );
  }
}
