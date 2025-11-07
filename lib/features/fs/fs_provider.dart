import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import 'fs_models.dart';

class FsProvider extends ChangeNotifier {
  final _api = ApiClient();

  String _currentPath = '/';
  List<FsItem> _items = [];
  bool _loading = false;
  String? _error;

  String get currentPath => _currentPath;
  List<FsItem> get items => _items;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load(String path) async {
    try {
      _loading = true;
      _error = null;
      notifyListeners();

      final res = await _api.dio.get(
        '/fs/list',
        queryParameters: {'path': path},
      );

      final data = res.data as Map<String, dynamic>;
      final list = (data['items'] as List)
          .map((e) => FsItem.fromJson(e as Map<String, dynamic>))
          .toList();

      _currentPath = path;
      _items = list;
      _loading = false;
      notifyListeners();
    } catch (e) {
      _loading = false;
      _error = 'Erro ao carregar diretório.';
      notifyListeners();
    }
  }

  Future<void> createFolder(String name) async {
    try {
      await _api.dio.post(
        '/fs/folder',
        data: {'pathParent': _currentPath, 'name': name},
      );
      await load(_currentPath);
    } catch (e) {
      _error = 'Erro ao criar pasta.';
      notifyListeners();
    }
  }

  Future<void> deleteItem(FsItem item) async {
    final fullPath = _joinPath(_currentPath, item.name);
    try {
      if (item.type == FsItemType.folder) {
        await _api.dio.delete('/fs/folder', data: {'path': fullPath});
      } else {
        await _api.dio.delete('/fs/file', data: {'path': fullPath});
      }
      await load(_currentPath);
    } catch (e) {
      _error = 'Erro ao excluir item.';
      notifyListeners();
    }
  }

  Future<void> renameItem(FsItem item, String newName) async {
    final fullPath = _joinPath(_currentPath, item.name);
    try {
      if (item.type == FsItemType.folder) {
        await _api.dio.patch(
          '/fs/folder',
          data: {'path': fullPath, 'newName': newName},
        );
      } else {
        await _api.dio.patch(
          '/fs/file',
          data: {'path': fullPath, 'newName': newName},
        );
      }
      await load(_currentPath);
    } catch (e) {
      _error = 'Erro ao renomear.';
      notifyListeners();
    }
  }

  Future<void> moveItem(FsItem item, String newParentPath) async {
    // IMPORTANTE: requer endpoints de move no backend
    final fromPath = _joinPath(_currentPath, item.name);
    final toPath = _joinPath(newParentPath, item.name);

    try {
      if (item.type == FsItemType.folder) {
        await _api.dio.patch(
          '/fs/folder/move',
          data: {'fromPath': fromPath, 'toPath': toPath},
        );
      } else {
        await _api.dio.patch(
          '/fs/file/move',
          data: {'fromPath': fromPath, 'toPath': toPath},
        );
      }
      await load(_currentPath);
    } catch (e) {
      _error = 'Erro ao mover.';
      notifyListeners();
    }
  }

  String _joinPath(String base, String name) {
    if (base == '/' || base.isEmpty) return '/$name';
    return '$base/$name';
  }
}
