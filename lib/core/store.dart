import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Everything the app remembers is one small JSON file. Saves are grouped together and go through a
/// temporary file, so closing the app in the middle of a save cannot damage it.
class Store {
  Store(this.dir) {
    _data = _read();
  }

  /// Same name as in the first versions, so students keep their profile when they update.
  static const fileName = 'study_dz_v7_state.json';

  /// Written by earlier versions and no longer wanted. They are deleted at the next save: the first
  /// four belonged to a "Google sign-in" that was never a real one.
  static const _obsolete = {
    'isGoogleSignedIn', 'accountName', 'accountEmail', 'isGuest', //
    'isDarkMode', 'hasSeenWalkthrough',
  };

  final Directory dir;
  late Map<String, dynamic> _data;
  final Map<String, Object? Function()> _parts = {};
  Timer? _timer;
  Future<void> _queue = Future.value();

  Map<String, dynamic> get data => _data;

  /// A nested part of the file, or an empty map.
  Map<String, dynamic> section(String key) {
    final v = _data[key];
    return v is Map ? Map<String, dynamic>.from(v) : {};
  }

  /// [value] is asked for the current content of [key] every time the file is saved.
  void register(String key, Object? Function() value) => _parts[key] = value;

  void save() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), flush);
  }

  /// Writes now. Used when the app goes to the background.
  Future<void> flush() {
    _timer?.cancel();
    _data = {
      for (final e in _data.entries)
        if (!_obsolete.contains(e.key)) e.key: e.value,
      for (final e in _parts.entries) e.key: e.value(),
    };
    final text = jsonEncode(_data);
    return _queue = _queue.then((_) async {
      try {
        final tmp = File('${dir.path}/$fileName.tmp'), real = File('${dir.path}/$fileName');
        await tmp.writeAsString(text, flush: true);
        if (await real.exists()) await real.copy('${real.path}.bak');
        await tmp.rename(real.path);
      } catch (_) {}
    });
  }

  Map<String, dynamic> _read() {
    for (final name in [fileName, '$fileName.bak']) {
      try {
        final f = File('${dir.path}/$name');
        if (!f.existsSync()) continue;
        final m = jsonDecode(f.readAsStringSync());
        if (m is Map<String, dynamic>) return m;
      } catch (_) {}
    }
    return {};
  }
}
