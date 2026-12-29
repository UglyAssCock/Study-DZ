import 'package:flutter/foundation.dart';

import '../core/store.dart';

/// Where the student stopped in a document.
class ReadMark {
  ReadMark(this.path, this.page, this.pages, this.at);
  final String path;

  /// Page last seen, starting at 1.
  int page;
  int pages;
  DateTime at;

  double get part => pages <= 0 ? 0 : (page / pages).clamp(0.0, 1.0);
  bool get finished => pages > 0 && page >= pages;
}

/// Favourites, recently opened documents and reading positions.
class Progress extends ChangeNotifier {
  Progress(this._store) {
    final m = _store.section('progress');
    for (final p in m['favourites'] as List? ?? const []) {
      _favourites.add('$p');
    }
    for (final r in m['recent'] as List? ?? const []) {
      if (r is! Map) continue;
      final at = DateTime.tryParse('${r['at']}');
      if (at != null) _recent.add(ReadMark('${r['path']}', r['page'] as int? ?? 1, r['pages'] as int? ?? 0, at));
    }
    _store.register('progress', () => {
          'favourites': _favourites.toList(),
          'recent': [
            for (final r in _recent) {'path': r.path, 'page': r.page, 'pages': r.pages, 'at': r.at.toIso8601String()},
          ],
        });
  }

  static const _keep = 60;
  final Store _store;
  final Set<String> _favourites = {};
  final List<ReadMark> _recent = [];

  /// Newest first.
  List<String> get favourites => _favourites.toList().reversed.toList();
  List<ReadMark> get recent => List.unmodifiable(_recent);

  bool isFavourite(String path) => _favourites.contains(path);

  bool toggleFavourite(String path) {
    final added = _favourites.add(path);
    if (!added) _favourites.remove(path);
    _changed();
    return added;
  }

  ReadMark? markOf(String path) {
    for (final r in _recent) {
      if (r.path == path) return r;
    }
    return null;
  }

  void opened(String path, int pages, DateTime now) {
    final old = markOf(path);
    _recent.remove(old);
    _recent.insert(0, ReadMark(path, old?.page ?? 1, pages, now));
    if (_recent.length > _keep) _recent.removeRange(_keep, _recent.length);
    _changed();
  }

  /// Quiet on purpose: turning pages must not rebuild the screens underneath.
  void atPage(String path, int page) {
    final r = markOf(path);
    if (r == null || r.page == page) return;
    r.page = page;
    _store.save();
  }

  void forget(String path) {
    _recent.removeWhere((r) => r.path == path);
    _changed();
  }

  void refresh() => notifyListeners();

  void _changed() {
    _store.save();
    notifyListeners();
  }
}
