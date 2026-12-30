import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/ads/ad_source.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/library.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/main.dart';

/// Folder for pictures of the screens. Empty: the tests only check that everything fits.
/// `flutter test test/screens_test.dart --dart-define=SHOTS=/some/folder`
const shotsDir = String.fromEnvironment('SHOTS');

final _index = File('files/index.txt').readAsStringSync();
final _catalogue = File('files/catalog.txt').readAsStringSync();

/// The real list of documents, read once.
final List<StudyFile> realFiles = parseLibrary(_index, _catalogue);

bool _fonts = false;

/// The app's own fonts and the icons.
Future<void> loadFonts() async {
  if (_fonts) return;
  _fonts = true;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Baloo', [for (final w in ['Medium', 'Bold', 'ExtraBold']) 'assets/fonts/BalooBhaijaan2-$w.ttf']);
  final flutter = File(Platform.resolvedExecutable).parent.path.split('/bin/cache').first;
  final icons = File('$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) await load('MaterialIcons', [icons.path]);
  await load('Symbols', ['assets/fonts/NotoColorEmoji-Symbols.ttf']);
}

Directory tempDir() {
  final d = Directory.systemTemp.createTempSync('study_dz_test');
  addTearDown(() => d.existsSync() ? d.deleteSync(recursive: true) : null);
  return d;
}

/// The whole app without network or Android, on a fixed date or with a [clock] that moves.
App testApp({DateTime? now, DateTime Function()? clock, Directory? dir, void Function(App app)? setUp, bool files = true, AdSource? ads}) {
  final app = App(Store(dir ?? tempDir()), now: clock ?? () => now ?? DateTime(2026, 12, 29, 17, 20), adSource: ads ?? FakeAds(supported: false));
  app.calendar.use(File('assets/calendar.json').readAsStringSync());
  if (files) app.library.setFiles(realFiles);
  setUp?.call(app);
  return app;
}

/// Ads without Google: they arrive after [wait], and the test closes them.
class FakeAds extends AdSource {
  FakeAds({this.supported = true, this.connected = true, this.wait = Duration.zero, this.none = false});

  @override
  final bool supported;
  bool connected, none;
  Duration wait;

  /// What was asked for, what covered the screen, and what covers it now.
  final asked = <AdKind>[], shown = <AdKind>[];
  FakeAd? open;
  int banners = 0;

  @override
  Future<void> start() async {}

  @override
  Future<bool> online() async => connected;

  @override
  Future<FullAd?> load(AdKind kind) async {
    asked.add(kind);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    return none || !connected ? null : FakeAd(this, kind);
  }

  @override
  Future<Strip?> banner(int width) async {
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (none || !connected) return null;
    banners++;
    return FakeStrip(width);
  }
}

class FakeAd extends FullAd {
  FakeAd(this._source, this.kind);
  final FakeAds _source;
  final AdKind kind;
  final _closed = Completer<bool>();

  @override
  Future<bool> show(void Function() visible) {
    _source
      ..open = this
      ..shown.add(kind);
    visible();
    return _closed.future;
  }

  void close({bool earned = false}) {
    _source.open = null;
    _closed.complete(earned);
  }

  @override
  void dispose() {}
}

class FakeStrip extends Strip {
  FakeStrip(this.width);
  final int width;

  @override
  Size get size => Size(width.toDouble(), 56);

  @override
  Widget get view => const ColoredBox(key: ValueKey('ad'), color: Color(0xFFB9C4D0), child: Center(child: Text('AD')));

  @override
  void dispose() {}
}

/// Answers of the Android side.
void mockAndroid(WidgetTester t, {Map<String, Object? Function(Map<Object?, Object?>? args)> answers = const {}}) {
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('dz.studydz.app/pdf'), (call) async {
    return answers[call.method]?.call(call.arguments as Map<Object?, Object?>?);
  });
}

class Phone {
  const Phone(this.name, this.size, {this.scale = 1});
  final String name;
  final Size size;
  final double scale;
}

const normalPhone = Phone('phone', Size(360, 780)), smallPhone = Phone('small', Size(320, 568), scale: 1.3), tablet = Phone('tablet', Size(800, 1180));

final _root = GlobalKey();

Future<void> pumpApp(WidgetTester t, App app, {Phone phone = normalPhone}) async {
  await t.runAsync(loadFonts);
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = phone.size * 2;
  t.view.padding = const FakeViewPadding(top: 48, bottom: 32);
  t.view.viewPadding = const FakeViewPadding(top: 48, bottom: 32);
  t.platformDispatcher.textScaleFactorTestValue = phone.scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(RepaintBoundary(key: _root, child: StudyDzApp(app)));
  await settle(t);
}

/// Lets animations finish. The mascot moves again and again, so pumpAndSettle cannot be used.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  if (shotsDir.isEmpty) return;
  await t.runAsync(() async {
    final box = _root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await box.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$shotsDir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// A 1 x 1 white PNG.
final whitePage = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, //
  0, 0, 12, 73, 68, 65, 84, 120, 156, 99, 248, 255, 255, 63, 0, 5, 254, 2, 254, 13, 239, 70, 184, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96,
  130,
]);
