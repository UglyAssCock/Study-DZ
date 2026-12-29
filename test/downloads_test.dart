import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/data/downloads.dart';
import 'package:study_dz/data/study_file.dart';

import 'support.dart';

/// A small web server that plays the part of GitHub.
void main() {
  late HttpServer server;
  late void Function(HttpRequest) answer;
  late Directory dir;
  late Downloads d;
  final f = StudyFile.fromPath('files/3as/3as_math_se_t1_exam_1.pdf')!;
  final asked = <String>[];

  setUp(() async {
    HttpOverrides.global = null;
    asked.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) {
      asked.add(r.uri.path);
      answer(r);
    });
    dir = tempDir();
    d = Downloads(dir, base: 'http://127.0.0.1:${server.port}');
    await d.load();
  });
  tearDown(() => server.close(force: true));

  List<String> onDisk() => [for (final x in d.dir.listSync()) x.uri.pathSegments.last];

  test('a document is saved once and opens without internet afterwards', () async {
    final bytes = List.generate(300000, (i) => i % 251);
    answer = (r) => r.response
      ..contentLength = bytes.length
      ..add(bytes)
      ..close();
    final active = d.start(f);
    expect(identical(d.start(f), active), isTrue, reason: 'a second tap joins the same download');
    final file = await active.result;
    expect(await file.readAsBytes(), bytes);
    expect((d.has(f), d.active(f), active.progress.value), (true, null, 1.0));
    await d.get(f);
    expect(asked, ['/files/3as/3as_math_se_t1_exam_1.pdf']);

    final again = Downloads(dir);
    await again.load();
    expect((again.has(f), again.count), (true, 1));
    await again.remove(f);
    expect(onDisk(), isEmpty);
  });

  Future<DownloadProblem?> problem() async {
    try {
      await d.get(f);
      return null;
    } on DownloadException catch (e) {
      return e.problem;
    }
  }

  test('a missing document is reported as missing', () async {
    answer = (r) => r.response
      ..statusCode = 404
      ..write('404: Not Found')
      ..close();
    expect(await problem(), DownloadProblem.missing);
    expect(d.has(f), isFalse);
    expect(onDisk(), isEmpty);
  });

  test('a cut connection leaves nothing behind and can be tried again', () async {
    answer = (r) async {
      final s = await r.response.detachSocket(writeHeaders: false);
      s.write('HTTP/1.1 200 OK\r\nContent-Length: 90000\r\n\r\n%PDF');
      await s.flush();
      s.destroy();
    };
    expect(await problem(), DownloadProblem.offline);
    expect(d.has(f), isFalse);
    expect(onDisk(), isEmpty);
    answer = (r) => r.response
      ..write('%PDF ok')
      ..close();
    expect(await problem(), isNull);
    expect(d.has(f), isTrue);
  });

  test('no server at all', () async {
    await server.close(force: true);
    expect(await problem(), DownloadProblem.offline);
  });

  test('a download can be stopped', () async {
    answer = (r) async {
      try {
        r.response.contentLength = 5000000;
        for (var i = 0; i < 50; i++) {
          r.response.add(List.filled(100000, 1));
          await r.response.flush();
          if (i == 2) d.cancel(f);
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        await r.response.close();
      } catch (_) {}
    };
    expect(await problem(), DownloadProblem.cancelled);
    expect(d.has(f), isFalse);
    expect(onDisk(), isEmpty);
  });

  test('pieces of an interrupted download are removed at the next start', () async {
    File('${d.dir.path}/x.pdf.part').writeAsStringSync('half');
    File('${d.dir.path}/empty.pdf').writeAsStringSync('');
    final again = Downloads(dir);
    await again.load();
    expect(again.count, 0);
    expect(onDisk(), isNot(contains('x.pdf.part')));
  });
}
