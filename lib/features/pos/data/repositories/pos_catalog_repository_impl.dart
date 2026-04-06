import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/utils/either.dart';
import '../../../../core/utils/paginated.dart';
import '../../../items/data/mappers/item_mapper.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/domain/value_objects/item_query.dart';
import '../datasources/pos_local_ds.dart';
import '../datasources/pos_catalog_remote_ds.dart';

class PosCatalogRepositoryImpl {
  const PosCatalogRepositoryImpl({
    required PosCatalogRemoteDataSource remoteDataSource,
    required PosLocalDataSource localDataSource,
    required ItemMapper mapper,
  }) : _remoteDataSource = remoteDataSource,
       _localDataSource = localDataSource,
       _mapper = mapper;

  final PosCatalogRemoteDataSource _remoteDataSource;
  final PosLocalDataSource _localDataSource;
  final ItemMapper _mapper;

  Future<List<ItemEntity>> getCachedFirstPage(
    ItemQuery query, {
    String? priceList,
    String? warehouse,
  }) {
    return _localDataSource.loadCachedPosCatalogPage(
      query: query,
      priceList: priceList,
      warehouse: warehouse,
    );
  }

  Future<Either<Failure, Paginated<ItemEntity>>> getItems(
    ItemQuery query, {
    String? priceList,
    String? warehouse,
  }) async {
    try {
      final remoteItems = await _remoteDataSource.fetchItems(
        query,
        priceList: priceList,
        warehouse: warehouse,
      );
      final List<ItemEntity> entities = remoteItems
          .map(_mapper.toEntity)
          .toList(growable: false);
      await _localDataSource.saveCachedPosCatalogPage(
        query: query,
        items: entities,
        priceList: priceList,
        warehouse: warehouse,
      );
      return Right<Failure, Paginated<ItemEntity>>(
        Paginated<ItemEntity>(
          items: entities,
          hasMore: remoteItems.length == query.limit,
          nextOffset: query.offset + remoteItems.length,
        ),
      );
    } catch (error) {
      return Left<Failure, Paginated<ItemEntity>>(mapExceptionToFailure(error));
    }
  }

  Future<Either<Failure, ItemEntity>> getItemDetail(
    String id, {
    String? priceList,
    String? warehouse,
  }) async {
    try {
      final remote = await _remoteDataSource.fetchItemDetail(
        id,
        priceList: priceList,
        warehouse: warehouse,
      );
      return Right<Failure, ItemEntity>(_mapper.toEntity(remote));
    } catch (error) {
      return Left<Failure, ItemEntity>(mapExceptionToFailure(error));
    }
  }
}
