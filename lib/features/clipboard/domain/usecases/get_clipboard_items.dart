import 'package:injectable/injectable.dart';
import '../../domain/entities/clipboard_item.dart';
import '../../domain/repositories/clipboard_repository.dart';

@injectable
class GetClipboardItems {
  final ClipboardRepository _repository;

  GetClipboardItems(this._repository);

  Stream<List<ClipboardItem>> call({int? limit, int offset = 0}) {
    return _repository.getClipboardItems(limit: limit, offset: offset);
  }
}
