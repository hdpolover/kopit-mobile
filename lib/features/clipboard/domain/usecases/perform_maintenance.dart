import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/clipboard_repository.dart';

@injectable
class PerformMaintenance implements UseCase<void, NoParams> {
  final ClipboardRepository _repository;

  PerformMaintenance(this._repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    try {
      await _repository.performMaintenance();
      return const Right(null);
    } catch (e) {
      // Maintenance failure shouldn't necessarily block the app, but logging it is good.
      // We return a failure but often the UI might ignore it for background tasks.
      return Left(DatabaseFailure(e.toString()));
    }
  }
}
