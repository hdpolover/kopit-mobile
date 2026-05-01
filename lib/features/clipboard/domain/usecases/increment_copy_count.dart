import 'package:injectable/injectable.dart';
import '../repositories/clipboard_repository.dart';

@injectable
class IncrementCopyCount {
  final ClipboardRepository _repository;

  IncrementCopyCount(this._repository);

  Future<void> call(int id) => _repository.incrementCopyCount(id);
}
