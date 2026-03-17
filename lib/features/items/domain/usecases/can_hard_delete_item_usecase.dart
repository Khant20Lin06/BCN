import '../../../../core/error/failure.dart';
import '../../../../core/utils/either.dart';
import '../repositories/item_repository.dart';

class CanHardDeleteItemUseCase {
  const CanHardDeleteItemUseCase(this._repository);

  final ItemRepository _repository;

  Future<Either<Failure, bool>> execute({
    required String id,
    String? itemCode,
  }) {
    return _repository.canHardDeleteItem(id: id, itemCode: itemCode);
  }
}
