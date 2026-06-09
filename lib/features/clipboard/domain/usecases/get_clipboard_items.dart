import 'package:injectable/injectable.dart';
import 'package:kopit/core/enums/sort_order.dart';
import '../../domain/entities/clipboard_item.dart';
import '../../domain/repositories/clipboard_repository.dart';

@injectable
class GetClipboardItems {
  final ClipboardRepository _repository;

  GetClipboardItems(this._repository);

  Stream<List<ClipboardItem>> call({
    int? limit,
    int offset = 0,
    SortOrder sortOrder = SortOrder.newest,
    String? typeFilter,
  }) {
    return _repository.getClipboardItems(
      limit: limit,
      offset: offset,
      sortOrder: sortOrder,
      typeFilter: typeFilter,
    );
  }
}
