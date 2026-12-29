import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/app_info.dart';
import 'study_file.dart';

enum DownloadProblem { offline, missing, noSpace, cancelled, other }

class DownloadException implements Exception {
  const DownloadException(this.problem);
  final DownloadProblem problem;
}

class ActiveDownload {
  final progress = ValueNotifier<double?>(null);
  late final Future<File> result;
  bool cancelled = false;
}

/// Documents kept on the phone.
///
/// A document goes straight from the network to the disk in small pieces. The first versions built it
/// in memory first, which needed several times its size and crashed weak phones on large books.
class Downloads extends ChangeNotifier {
  Downloads(Directory filesDir, {HttpClient Function()? http, this.base = contentBase})
      : dir = Directory('${filesDir.path}/offline_files'),
        _http = http ?? HttpClient.new;

  final Directory dir;
  final String base;
  final HttpClient Function() _http;
  final Set<String> _have = {};
  final Map<String, ActiveDownload> _active = {};

  Future<void> load() async {
    try {
      await dir.create(recursive: true);
      await for (final f in dir.list()) {
        final name = f.uri.pathSegments.last;
        if (f is! File) continue;
        if (name.endsWith('.part')) {
          await f.delete(); // left over from a download that was interrupted
        } else if (await f.length() > 0) {
          _have.add(name);
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  static String _name(StudyFile f) => f.path.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

  File fileOf(StudyFile f) => File('${dir.path}/${_name(f)}');
  bool has(StudyFile f) => _have.contains(_name(f));
  int get count => _have.length;
  ActiveDownload? active(StudyFile f) => _active[_name(f)];

  /// Returns the document, downloading it when needed. A second call joins the running download.
  Future<File> get(StudyFile f) => has(f) ? Future.value(fileOf(f)) : start(f).result;

  ActiveDownload start(StudyFile f) {
    final name = _name(f);
    final running = _active[name];
    if (running != null) return running;
    final d = ActiveDownload();
    _active[name] = d;
    d.result = _run(f, d).whenComplete(() {
      _active.remove(name);
      notifyListeners();
    });
    d.result.ignore(); // errors reach whoever awaits it
    notifyListeners();
    return d;
  }

  void cancel(StudyFile f) => active(f)?.cancelled = true;

  Future<File> _run(StudyFile f, ActiveDownload d) async {
    final target = fileOf(f), part = File('${target.path}.part');
    final client = _http()..connectionTimeout = const Duration(seconds: 20);
    RandomAccessFile? out;
    try {
      await dir.create(recursive: true);
      final req = await client.getUrl(Uri.parse(f.url(base)));
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        throw DownloadException(res.statusCode == 404 ? DownloadProblem.missing : DownloadProblem.other);
      }
      final total = res.contentLength > 0 ? res.contentLength : f.sizeKb * 1024;
      var done = 0;
      out = await part.open(mode: FileMode.write);
      await for (final chunk in res.timeout(const Duration(seconds: 30))) {
        if (d.cancelled) throw const DownloadException(DownloadProblem.cancelled);
        await out.writeFrom(chunk);
        done += chunk.length;
        if (total > 0) d.progress.value = (done / total).clamp(0.0, 1.0);
      }
      await out.close();
      out = null;
      if (done == 0 || (res.contentLength > 0 && done != res.contentLength)) {
        throw const DownloadException(DownloadProblem.offline);
      }
      await part.rename(target.path);
      _have.add(_name(f));
      return target;
    } on DownloadException {
      rethrow;
    } on FileSystemException catch (e) {
      throw DownloadException(e.osError?.errorCode == 28 ? DownloadProblem.noSpace : DownloadProblem.other);
    } on SocketException {
      throw const DownloadException(DownloadProblem.offline);
    } on TimeoutException {
      throw const DownloadException(DownloadProblem.offline);
    } on HttpException {
      throw const DownloadException(DownloadProblem.offline);
    } on HandshakeException {
      throw const DownloadException(DownloadProblem.offline);
    } finally {
      client.close(force: true);
      try {
        await out?.close();
        if (await part.exists()) await part.delete();
      } catch (_) {}
    }
  }

  Future<void> remove(StudyFile f) async {
    try {
      final file = fileOf(f);
      if (await file.exists()) await file.delete();
    } catch (_) {}
    _have.remove(_name(f));
    notifyListeners();
  }

  Future<int> usedKb() async {
    var bytes = 0;
    try {
      await for (final f in dir.list()) {
        if (f is File) bytes += await f.length();
      }
    } catch (_) {}
    return bytes ~/ 1024;
  }
}
