import 'package:injectable/injectable.dart';
import '../repositories/clipboard_repository.dart';

/// Returns the distinct clip types present in storage, used to build the
/// type-filter chips. Returns raw values (like [GetClipboardItems]) rather than
/// an Either, since callers treat an empty list as the only failure mode.
@injectable
class GetDistinctTypes {
  final ClipboardRepository _repository;

  GetDistinctTypes(this._repository);

  Future<List<String>> call() => _repository.getDistinctTypes();
}
