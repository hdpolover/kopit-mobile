import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/clipboard_repository.dart';

class EditClipParams extends Equatable {
  final int id;
  final String content;

  const EditClipParams({required this.id, required this.content});

  @override
  List<Object> get props => [id, content];
}

@injectable
class UpdateClipboardItem implements UseCase<void, EditClipParams> {
  final ClipboardRepository _repository;

  UpdateClipboardItem(this._repository);

  @override
  Future<Either<Failure, void>> call(EditClipParams params) async {
    try {
      await _repository.updateClipboardContent(params.id, params.content);
      return const Right(null);
    } catch (e) {
      return Left(GenericFailure(e.toString()));
    }
  }
}
