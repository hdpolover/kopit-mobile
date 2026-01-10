import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/clipboard_repository.dart';

@injectable
class DeleteAllClipboardItems implements UseCase<void, NoParams> {
  final ClipboardRepository _repository;

  DeleteAllClipboardItems(this._repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    try {
      await _repository.deleteAllClipboardItems();
      return const Right(null);
    } catch (e) {
      return Left(GenericFailure(e.toString()));
    }
  }
}

