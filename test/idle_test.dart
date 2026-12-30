import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/ui/fennec.dart';

import 'support.dart';

/// How many of the next ten seconds, in percent, the screen is being redrawn.
Future<int> busy(WidgetTester t) async {
  var frames = 0;
  for (var i = 0; i < 200; i++) {
    await t.pump(const Duration(milliseconds: 50));
    if (t.binding.hasScheduledFrame) frames++;
  }
  return frames ~/ 2;
}

/// Redrawing a screen that nobody touches empties the battery.
void main() {
  testWidgets('the fennec moves from time to time and rests in between', (t) async {
    Widget page({required bool visible}) => TickerMode(enabled: visible, child: const Center(child: Fennec()));
    await t.pumpWidget(page(visible: true));
    expect(await busy(t), inInclusiveRange(8, 18));
    await t.pumpWidget(page(visible: false));
    expect(await busy(t), 0, reason: 'a hidden fennec does not move');
  });

  testWidgets('every tab rests while nobody touches it', (t) async {
    mockAndroid(t);
    final app = testApp(setUp: (a) => a.settings.update((s) {
          s.onboarded = true;
          s.level = '3AS';
          s.stream = 'SE';
        }));
    await pumpApp(t, app);
    for (var tab = 0; tab < 5; tab++) {
      app.tab.value = tab;
      await settle(t);
      final fennecs = find.byType(Fennec).evaluate().where(TickerMode.of).length;
      expect(await busy(t), lessThanOrEqualTo(18 * fennecs), reason: 'tab $tab, $fennecs fennecs');
    }
  });
}
