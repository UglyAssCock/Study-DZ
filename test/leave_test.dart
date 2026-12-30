import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/store.dart';

import 'support.dart';

/// Android closes the app as soon as it is asked to, without waiting for a save that is still running.
void main() {
  testWidgets('what was changed just before leaving is on the disk when the app closes', (t) async {
    mockAndroid(t);
    final dir = tempDir(), file = File('${dir.path}/${Store.fileName}');
    String? atClosing;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') atClosing = file.existsSync() ? file.readAsStringSync() : '';
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final app = testApp(
      dir: dir,
      setUp: (a) => a.settings.update((s) {
        s.onboarded = true;
        s.level = '3AS';
        s.stream = 'SE';
        s.guide = 99;
      }),
    );
    await pumpApp(t, app);

    await t.binding.handlePopRoute(); // the back key
    await settle(t);
    app.settings.update((s) => s.name = 'Amine');
    await t.tap(find.text('خروج'));
    for (var i = 0; i < 40 && atClosing == null; i++) {
      await t.pump(const Duration(milliseconds: 20));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    }
    expect(atClosing, contains('Amine'));
  });
}
