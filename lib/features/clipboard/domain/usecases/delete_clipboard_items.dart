import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/clipboard_repository.dart';

/// Deletes multiple clips in one operation (multi-select bulk delete).
@injectable
class DeleteClipboardItems implements UseCase<void, List<int>> {
  final ClipboardRepository _repository;

  DeleteClipboardItems(this._repository);

  @override
  Future<Either<Failure, void>> call(List<int> ids) async {
    try {
      await _repository.deleteClips(ids);
      return const Right(null);
    } catch (e) {
      return Left(GenericFailure(e.toString()));
    }
  }
}
