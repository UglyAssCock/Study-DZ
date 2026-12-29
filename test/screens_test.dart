import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('home', (t) async {
    mockAndroid(t);
    final app = testApp(setUp: (a) => a.settings.update((s) {
          s.onboarded = true;
          s.guide = 99;
          s.name = 'سارة';
        }));
    await pumpApp(t, app);
    for (var i = 0; i < 5; i++) {
      app.tab.value = i;
      await settle(t);
      await shot(t, 'tab$i');
    }
  });
}
