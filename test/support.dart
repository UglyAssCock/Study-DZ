import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/library.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/main.dart';
import 'package:study_dz/ui/theme.dart';

/// Folder for pictures of the screens. Empty: the tests only check that everything fits.
/// `flutter test test/screens_test.dart --dart-define=SHOTS=/some/folder`
const shotsDir = String.fromEnvironment('SHOTS');

final _index = File('files/index.txt').readAsStringSync();
final _catalogue = File('files/catalog.txt').readAsStringSync();

/// The real list of documents, read once.
final List<StudyFile> realFiles = parseLibrary(_index, _catalogue);

bool _fonts = false;

/// The app's own fonts, the icons and, when the computer has them, colour emoji.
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
  final emoji = File('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf');
  if (shotsDir.isNotEmpty && emoji.existsSync()) {
    await load('Emoji', [emoji.path]);
    extraFonts = const ['Emoji'];
  }
}

Directory tempDir() {
  final d = Directory.systemTemp.createTempSync('study_dz_test');
  addTearDown(() => d.existsSync() ? d.deleteSync(recursive: true) : null);
  return d;
}

/// The whole app on a fixed date, without network or Android.
App testApp({DateTime? now, Directory? dir, void Function(App app)? setUp, bool files = true}) {
  final app = App(Store(dir ?? tempDir()), now: () => now ?? DateTime(2026, 12, 29, 17, 20));
  app.calendar.use(File('assets/calendar.json').readAsStringSync());
  if (files) app.library.setFiles(realFiles);
  setUp?.call(app);
  return app;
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

/// Lets animations finish. The mascot never stops moving, so pumpAndSettle cannot be used.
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
