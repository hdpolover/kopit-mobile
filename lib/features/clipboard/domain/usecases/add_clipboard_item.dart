import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/clipboard_repository.dart';

@injectable
class AddClipboardItem implements UseCase<void, String> {
  final ClipboardRepository _repository;

  AddClipboardItem(this._repository);

  @override
  Future<Either<Failure, void>> call(String content) async {
    try {
      if (content.isEmpty) {
        return Left(ValidationFailure('Content cannot be empty'));
      }
      await _repository.addClipboardItem(content);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}

