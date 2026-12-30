import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/app_info.dart';
import '../core/store.dart';
import 'coefficients.dart';
import 'search.dart';
import 'study_file.dart';

const _streamFlags = {'S': 'SE', 'M': 'MATH', 'T': 'TM', 'G': 'GE', 'P': 'LP', 'L': 'LE', 'A': 'TC_ST', 'B': 'TC_L'};

/// Joins the list of documents (files/index.txt) with what is known about them (files/catalog.txt).
///
/// A catalogue line is `name, pages, size in KB, first year, flags, school, topic`, separated by tabs.
/// Flags: "s" a solution is included, "m" mock exam, "x" not to be shown, and one capital letter for each
/// stream named in the document. An eighth column holds the real name of a document that is not what its
/// file name says. A copy of another document is `name, =name of the original`, then its own real name.
List<StudyFile> parseLibrary(String index, String catalogue) {
  final lines = <String, String>{};
  for (final line in const LineSplitter().convert(catalogue)) {
    final tab = line.indexOf('\t');
    if (tab > 0) lines[line.substring(0, tab)] = line;
  }
  final searchText = <String, String>{};
  final out = <StudyFile>[];
  for (final raw in const LineSplitter().convert(index)) {
    final path = raw.trim();
    if (path.isEmpty) continue;
    var id = catalogueName(path);
    var c = lines[id]?.split('\t') ?? const <String>[];
    var names = c.length > 7 ? c[7] : '';
    if (c.length > 1 && c[1].startsWith('=')) {
      names = c.length > 2 ? c[2] : '';
      id = c[1].substring(1);
      c = lines[id]?.split('\t') ?? const <String>[];
    }
    String col(int i) => i < c.length ? c[i] : '';
    final flags = col(4), school = col(5), topic = col(6);
    if (flags.contains('x')) continue;
    final streams = flags.isEmpty ? const <String>[] : [for (final e in _streamFlags.entries) if (flags.contains(e.key)) e.value];
    // Several names: one paper for several streams.
    for (final name in names.split(' ')) {
      final f = StudyFile.fromPath(
        path,
        realName: name,
        pages: int.tryParse(col(1)) ?? 0,
        sizeKb: int.tryParse(col(2)) ?? 0,
        year: int.tryParse(col(3)),
        hasSolution: flags.contains('s'),
        isMock: flags.contains('m'),
        forStreams: streams,
        school: school,
        topic: topic,
        docId: id,
        search: school.isEmpty && topic.isEmpty ? '' : searchText.putIfAbsent(id, () => normalise('$school $topic')),
      );
      if (f != null) out.add(f);
    }
  }
  return out;
}

/// `files/2as/2as_math_12.pdf` is written `2as_math_12` in the catalogue; unusual paths stay whole.
String catalogueName(String path) {
  final slash = path.lastIndexOf('/');
  if (path.endsWith('.pdf') && path.startsWith('files/') && slash > 5) {
    final name = path.substring(slash + 1, path.length - 4);
    if (name.startsWith('${path.substring(6, slash)}_')) return name;
  }
  return path;
}

enum SyncResult { updated, upToDate, offline }

/// The list of documents, and every question the screens ask about it.
class Library extends ChangeNotifier {
  Library(this._store, {HttpClient Function()? http}) : _http = http ?? HttpClient.new;

  final Store _store;
  final HttpClient Function() _http;
  List<StudyFile> _files = const [];
  final Map<String, StudyFile> _byPath = {};
  final Map<String, List<StudyFile>> _visible = {};
  Map<String, dynamic> _sync = {};
  bool ready = false, syncing = false;

  List<StudyFile> get files => _files;
  StudyFile? byPath(String path) => _byPath[path];

  /// Called when the online copy of assets/calendar.json changed.
  void Function(String json)? onCalendar;

  Future<void> load() async {
    _sync = _store.section('sync');
    _store.register('sync', () => _sync);
    // Files saved online belong to one version of the app: after an update the bundled ones are newer.
    final useSaved = _sync['build'] == appBuild;
    if (!useSaved) _sync = {'build': appBuild};
    Future<String> text(String name, String asset) async {
      final f = File('${_store.dir.path}/$name');
      if (useSaved && await f.exists()) return f.readAsString();
      return rootBundle.loadString(asset, cache: false);
    }

    try {
      await _use(await text('index.txt', 'files/index.txt'), await text('catalog.txt', 'files/catalog.txt'));
    } catch (_) {}
    ready = true;
    notifyListeners();
    unawaited(_deleteOldCache());
  }

  Future<void> _use(String index, String catalogue) async {
    final files = await Isolate.run(() => parseLibrary(index, catalogue));
    if (files.isEmpty) return;
    setFiles(files);
  }

  @visibleForTesting
  void setFiles(List<StudyFile> files) {
    _files = files;
    _byPath
      ..clear()
      ..addEntries(files.map((f) => MapEntry(f.path, f)));
    _visible.clear();
    ready = true;
    notifyListeners();
  }

  /// Earlier versions kept a large JSON copy of the list.
  Future<void> _deleteOldCache() async {
    try {
      final f = File('${_store.dir.path}/study_dz_cloud_catalog.json');
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  /// Looks for new documents. Automatic checks run at most every 12 hours, and an unchanged list costs
  /// almost no mobile data because GitHub answers "not modified".
  Future<SyncResult> refresh({bool manual = false}) async {
    if (syncing) return SyncResult.upToDate;
    final last = DateTime.tryParse('${_sync['at']}');
    if (!manual && last != null && DateTime.now().difference(last).inHours.abs() < 12) return SyncResult.upToDate;
    syncing = true;
    if (manual) notifyListeners();
    var result = SyncResult.upToDate;
    final client = _http()..connectionTimeout = const Duration(seconds: 12);
    try {
      final index = await _download(client, 'files/index.txt', 'index.txt', (t) => 'files/'.allMatches(t).length > 100);
      final catalogue = await _download(client, 'files/catalog.txt', 'catalog.txt', (t) => t.contains('\t'));
      final calendar = await _download(client, 'assets/calendar.json', 'calendar.json', (t) => t.contains('"version"'));
      if (calendar != null) onCalendar?.call(calendar);
      if (index != null || catalogue != null) {
        Future<String> now(String? fresh, String name, String asset) async {
          final f = File('${_store.dir.path}/$name');
          return fresh ?? (await f.exists() ? await f.readAsString() : await rootBundle.loadString(asset, cache: false));
        }

        await _use(await now(index, 'index.txt', 'files/index.txt'), await now(catalogue, 'catalog.txt', 'files/catalog.txt'));
        result = SyncResult.updated;
      }
      _sync['at'] = DateTime.now().toIso8601String();
      _store.save();
    } catch (_) {
      result = SyncResult.offline;
    } finally {
      client.close(force: true);
      syncing = false;
      notifyListeners();
    }
    return result;
  }

  /// The new text, or null when it did not change or is not usable.
  Future<String?> _download(HttpClient client, String path, String name, bool Function(String) valid) async {
    final file = File('${_store.dir.path}/$name');
    final req = await client.getUrl(Uri.parse('$contentBase/$path')).timeout(const Duration(seconds: 15));
    final tag = _sync[name];
    if (tag is String && await file.exists()) req.headers.set(HttpHeaders.ifNoneMatchHeader, tag);
    final res = await req.close().timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      await res.drain<void>();
      return null;
    }
    final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 90));
    if (!valid(text)) return null;
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(text, flush: true);
    await tmp.rename(file.path);
    _sync[name] = res.headers.value(HttpHeaders.etagHeader);
    return text;
  }

  // ---- Questions -------------------------------------------------------------------------------

  /// Everything except official exams that is useful in [level] for [stream], each document once.
  List<StudyFile> of(String level, [String stream = '']) => _visible.putIfAbsent('$level|$stream', () {
        final best = <String, StudyFile>{};
        for (final f in _files) {
          if (f.level != level || f.isOfficial || !suits(f, stream)) continue;
          final other = best[f.docId];
          if (other == null || (other.stream != stream && f.stream == stream)) best[f.docId] = f;
        }
        return best.values.toList()..sort(_newestFirst);
      });

  List<StudyFile> ofSubject(String level, String stream, String subject) =>
      of(level, stream).where((f) => f.subject == subject).toList();

  Map<String, int> countBySubject(String level, String stream) {
    final m = <String, int>{};
    for (final f in of(level, stream)) {
      m[f.subject] = (m[f.subject] ?? 0) + 1;
    }
    return m;
  }

  /// Official exams, newest first.
  List<StudyFile> official(String level, {String? subject, String stream = ''}) {
    final seen = <String>{};
    return _files
        .where((f) =>
            f.isOfficial &&
            f.level == level &&
            (subject == null || f.subject == subject) &&
            (stream.isEmpty || f.stream == 'ALL' || f.stream == stream) &&
            seen.add(stream.isEmpty ? f.docId : '${f.subject}${f.year}'))
        .toList()
      ..sort((a, b) => (b.year ?? 0).compareTo(a.year ?? 0));
  }

  /// Papers of close streams are shared, as in the earlier versions of the app. In the first year the file
  /// names do not tell the common cores apart, so the heading of the paper decides when it names one.
  static bool suits(StudyFile f, String stream) {
    if (f.level == '1AS' && stream.isNotEmpty && f.forStreams.isNotEmpty) return f.forStreams.contains(stream);
    if (stream.isEmpty || f.stream == 'ALL' || f.stream == stream) return true;
    // Some papers are filed under one stream but written for others: their heading says so.
    if (f.forStreams.contains(stream) && hasSubject(f.level, stream, f.subject)) return true;
    const letters = {'LP', 'LE'};
    // Management has the philosophy programme and exam of technical mathematics.
    final sciences = f.subject == 'philo' ? const {'SE', 'MATH', 'TM', 'GE'} : const {'SE', 'MATH', 'TM'};
    if (sciences.contains(stream) && sciences.contains(f.stream)) return f.subject != 'science' && f.subject != 'engineering';
    // Literature has no third language, and foreign languages start with philosophy in the third year.
    if (letters.contains(stream) && letters.contains(f.stream)) {
      return !const {'third_lang', 'philo'}.contains(f.subject) || hasSubject(f.level, stream, f.subject);
    }
    return false;
  }

  /// Documents that match every word, the student's own level and stream first.
  List<StudyFile> search(SearchQuery q, {String level = '', String stream = ''}) {
    if (q.isEmpty) return const [];
    int rank(StudyFile f) => f.level != level ? 2 : (stream.isEmpty || suits(f, stream) ? 0 : 1);
    final best = <String, StudyFile>{};
    for (final f in _files) {
      final other = best[f.docId];
      if (other != null && rank(other) <= rank(f) && (other.stream == stream || f.stream != stream)) continue;
      if (q.matches(f)) best[f.docId] = f;
    }
    final list = best.values.toList();
    final place = {for (final f in list) f: rank(f) + (q.isAbout(f) ? 0 : 3)};
    list.sort((a, b) {
      final r = place[a]!.compareTo(place[b]!);
      return r != 0 ? r : _newestFirst(a, b);
    });
    return list;
  }

  static int _newestFirst(StudyFile a, StudyFile b) {
    final y = (b.year ?? 0).compareTo(a.year ?? 0);
    if (y != 0) return y;
    if (a.hasSolution != b.hasSolution) return a.hasSolution ? -1 : 1;
    if (a.school.isEmpty != b.school.isEmpty) return a.school.isEmpty ? 1 : -1;
    if (a.topic.isEmpty != b.topic.isEmpty) return a.topic.isEmpty ? 1 : -1;
    if (a.term != b.term) return a.term - b.term;
    if (a.type != b.type) return a.type.index - b.type.index;
    final n = (int.tryParse(a.number) ?? 1 << 30).compareTo(int.tryParse(b.number) ?? 1 << 30);
    return n != 0 ? n : a.path.compareTo(b.path);
  }
}
