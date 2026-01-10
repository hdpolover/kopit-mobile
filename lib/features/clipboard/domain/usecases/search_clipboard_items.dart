import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/clipboard_item.dart';
import '../repositories/clipboard_repository.dart';

@injectable
class SearchClipboardItems implements UseCase<List<ClipboardItem>, String> {
  final ClipboardRepository _repository;

  SearchClipboardItems(this._repository);

  @override
  Future<Either<Failure, List<ClipboardItem>>> call(String query) async {
    try {
      final results = await _repository.searchClipboardItems(query);
      return Right(results);
    } catch (e) {
      return Left(GenericFailure(e.toString()));
    }
  }
}

