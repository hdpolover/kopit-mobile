import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/clipboard_repository.dart';

@injectable
class DeleteClipboardItem implements UseCase<void, int> {
  final ClipboardRepository _repository;

  DeleteClipboardItem(this._repository);

  @override
  Future<Either<Failure, void>> call(int id) async {
    try {
      await _repository.deleteClipboardItem(id);
      return const Right(null);
    } catch (e) {
      return Left(GenericFailure(e.toString()));
    }
  }
}

