import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/ads/ad_policy.dart';
import 'package:study_dz/ads/ad_source.dart';
import 'package:study_dz/ads/ad_widgets.dart';
import 'package:study_dz/ads/ads.dart';
import 'package:study_dz/ads/ads_config.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/features/calculator_page.dart';
import 'package:study_dz/features/home_shell.dart';
import 'package:study_dz/features/info_pages.dart';
import 'package:study_dz/features/official_page.dart';
import 'package:study_dz/features/onboarding.dart';
import 'package:study_dz/features/rewards.dart';
import 'package:study_dz/features/saved_page.dart';
import 'package:study_dz/features/search_page.dart';
import 'package:study_dz/features/start_page.dart';
import 'package:study_dz/features/subject_page.dart';
import 'package:study_dz/features/viewer.dart';

import 'support.dart';

void main() {
  const open = AdKind.appOpen, full = AdKind.interstitial, rewarded = AdKind.rewarded;
  late FakeAds ads;
  late App app;

  /// A test that closes the app at its end.
  void adTest(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
        await body(t);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(minutes: 2)); // what was still on its way
        app.ads.dispose();
      });

  /// Starts the app as main() does. The clock follows the time that passes in the test.
  Future<void> start(WidgetTester t, {bool onboarded = true, FakeAds? source, Directory? dir}) async {
    ads = source ?? FakeAds();
    final zero = t.binding.clock.now();
    app = testApp(
      dir: dir,
      ads: ads,
      clock: () => DateTime(2026, 12, 29, 17).add(t.binding.clock.now().difference(zero)),
      setUp: (a) => a.settings.update((s) => s
        ..onboarded = onboarded
        ..guide = 99
        ..lang = 'en'
        ..level = '3AS'
        ..stream = 'SE'),
    );
    mockAndroid(t, answers: {
      'openPdf': (_) => {'pages': 3, 'width': 595, 'height': 842},
      'renderPage': (_) => whitePage,
    });
    app.ads.start(welcome: onboarded);
    await pumpApp(t, app);
  }

  /// Starts the app, closes its first ad and lets the pause between two ads go by.
  Future<void> startQuietly(WidgetTester t) async {
    await start(t);
    ads.open?.close();
    await t.pump(const Duration(seconds: AdsConfig.secondsBetween));
    await settle(t);
    ads.shown.clear();
  }

  StudyFile paper(int i) => app.library.of('3AS', 'SE').where((f) => f.type == DocType.exam).elementAt(i);

  Future<void> openPaper(WidgetTester t, int i) async {
    final file = paper(i);
    await t.runAsync(() async {
      final f = app.downloads.fileOf(file);
      await f.parent.create(recursive: true);
      await f.writeAsBytes([1, 2, 3]);
      await app.downloads.load();
    });
    openFile(t.element(find.byType(Scaffold).first), file);
    await settle(t);
  }

  Future<void> closePage(WidgetTester t) async {
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(t);
  }

  Future<void> away(WidgetTester t, Duration time) async {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump(time);
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(t);
  }

  group('when the app starts', () {
    adTest('the start screen waits for the ad, and the app is behind it', (t) async {
      await start(t, source: FakeAds(wait: const Duration(seconds: 3)));
      expect((find.byType(StartPage).evaluate().length, find.byType(HomeShell).evaluate().length, ads.shown.length), (1, 0, 0));
      await t.pump(const Duration(seconds: 2));
      await settle(t);
      expect(ads.shown, [open]);
      expect((find.byType(StartPage).evaluate().length, find.byType(HomeShell).evaluate().length), (0, 1));
      ads.open!.close();
      await settle(t);
      expect(ads.shown, [open]);
    });

    adTest('it does not wait long, and a late ad is kept for the next return', (t) async {
      await start(t, source: FakeAds(wait: const Duration(seconds: 20)));
      await t.pump(const Duration(seconds: AdsConfig.startSeconds));
      await settle(t);
      expect(find.byType(HomeShell), findsOneWidget);
      await t.pump(const Duration(seconds: 60));
      expect(ads.shown, isEmpty, reason: 'nobody is surprised by an ad in the middle of a page');
      await away(t, const Duration(minutes: AdsConfig.minutesAway));
      expect(ads.shown, [open]);
      ads.open!.close();
      await settle(t);
    });

    adTest('it does not wait at all without a connection, or when there is no ad', (t) async {
      await start(t, source: FakeAds(connected: false, wait: const Duration(seconds: 4)));
      expect((find.byType(HomeShell).evaluate().length, ads.shown.length), (1, 0));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
      app.ads.dispose();
      await start(t, source: FakeAds(none: true));
      expect((find.byType(HomeShell).evaluate().length, ads.shown.length), (1, 0));
    });

    adTest('there is no ad during the first set-up', (t) async {
      await start(t, onboarded: false);
      expect((find.byType(OnboardingPage).evaluate().length, find.byKey(const ValueKey('ad')).evaluate().length, ads.shown.length), (1, 0, 0));
      app.settings.update((s) => s.onboarded = true);
      await settle(t);
      expect((find.byType(HomeShell).evaluate().length, ads.shown.length), (1, 0));
      expect(ads.asked, containsAll([open, full, rewarded]), reason: 'the next ones are ready');
    });

    adTest('somebody who left during the start screen is not followed by an ad', (t) async {
      await start(t, source: FakeAds(wait: const Duration(seconds: 3)));
      await away(t, const Duration(seconds: 20));
      expect((find.byType(HomeShell).evaluate().length, ads.shown.length), (1, 0));
    });
  });

  group('a document', () {
    adTest('has one ad, when it opens', (t) async {
      await startQuietly(t);
      await openPaper(t, 0);
      expect(ads.shown, [full]);
      expect(find.byType(ViewerPage), findsOneWidget, reason: 'it is downloaded behind the ad');
      ads.open!.close();
      await t.pump(const Duration(seconds: 60));
      await closePage(t);
      expect(ads.shown, [full]);
      await openPaper(t, 1);
      expect(ads.shown, [full, full]);
      ads.open!.close();
      await settle(t);
    });

    adTest('has it when it is closed, if it was too early before', (t) async {
      await startQuietly(t);
      await openPaper(t, 0);
      ads.open!.close();
      await settle(t);
      await closePage(t);
      await openPaper(t, 1);
      expect(ads.shown, [full], reason: 'less than ${AdsConfig.secondsBetween} seconds after the last one');
      await t.pump(const Duration(seconds: AdsConfig.secondsBetween));
      await closePage(t);
      expect(ads.shown, [full, full]);
      ads.open!.close();
      await settle(t);
    });

    adTest('is never covered by the ad of the start', (t) async {
      await startQuietly(t);
      await openPaper(t, 0);
      ads.open!.close();
      await away(t, const Duration(hours: 1));
      expect(ads.shown, [full]);
    });
  });

  adTest('the calculator has one ad, the first time it is opened', (t) async {
    await startQuietly(t);
    await t.tap(find.text('Average').last);
    await settle(t);
    expect(find.byType(CalculatorPage), findsOneWidget);
    expect(ads.shown, [full]);
    ads.open!.close();
    await t.pump(const Duration(minutes: 5));
    await t.tap(find.text('My year').last);
    await settle(t);
    await t.tap(find.text('Average').last);
    await settle(t);
    expect(ads.shown, [full]);
  });

  adTest('coming back to the app has an ad after ${AdsConfig.minutesAway} minutes', (t) async {
    await startQuietly(t);
    await away(t, const Duration(minutes: AdsConfig.minutesAway - 1));
    expect(ads.shown, isEmpty);
    await away(t, const Duration(minutes: AdsConfig.minutesAway));
    expect(ads.shown, [open]);
    await away(t, const Duration(minutes: 30));
    expect(ads.shown, [open], reason: 'the first one is still there');
    ads.open!.close();
    await settle(t);
    await away(t, const Duration(minutes: AdsConfig.minutesAway));
    expect(ads.shown, [open, open]);
  });

  group('an ad-free session', () {
    adTest('hides every ad and then ends', (t) async {
      await startQuietly(t);
      expect(find.byKey(const ValueKey('ad')), findsOneWidget);
      app.ads.startAdFree();
      await settle(t);
      expect(find.byKey(const ValueKey('ad')), findsNothing);
      await openPaper(t, 0);
      await t.pump(const Duration(minutes: 1));
      await closePage(t);
      await away(t, const Duration(minutes: 30));
      expect(ads.shown, isEmpty);
      await t.pump(const Duration(minutes: AdsConfig.adFreeMinutes));
      await settle(t);
      expect(find.byKey(const ValueKey('ad')), findsOneWidget);
      await openPaper(t, 1);
      expect(ads.shown, [full]);
    });

    adTest('is won by watching an ad to its end', (t) async {
      await startQuietly(t);
      app.tab.value = 4;
      await settle(t);
      Future<void> ask() async {
        await t.tap(find.byType(AdFreeCard));
        await settle(t);
        await t.tap(find.text('Watch the ad'));
        await settle(t);
        expect(ads.open!.kind, rewarded);
      }

      await ask();
      ads.open!.close();
      await settle(t);
      expect((app.ads.policy.adFree, find.text('The ad was closed before the end').evaluate().length), (false, 1));
      await t.pump(const Duration(seconds: 5));
      await ask();
      ads.open!.close(earned: true);
      await settle(t);
      expect(app.ads.policy.adFree, isTrue);
    });

    adTest('waits for an ad that is not ready, but not for ever', (t) async {
      await startQuietly(t);
      final context = t.element(find.byType(HomeShell));
      Future<bool> ask() => offerForAd(context, title: 'T', body: 'B', always: true);

      ads.none = true; // the one that is ready is the last one for now
      var won = ask();
      await settle(t);
      await t.tap(find.text('Watch the ad'));
      await settle(t);
      ads.open!.close(earned: true);
      expect(await won, isTrue);
      await settle(t);

      ads
        ..none = false
        ..wait = const Duration(seconds: 3);
      won = ask();
      await settle(t);
      await t.tap(find.text('Watch the ad'));
      await settle(t);
      expect(find.text('The ad is coming...'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await settle(t);
      expect(find.text('The ad is coming...'), findsNothing);
      ads.wait = const Duration(minutes: 1);
      ads.open!.close(earned: true);
      expect(await won, isTrue);
      await settle(t);
      won = ask();
      await settle(t);
      await t.tap(find.text('Watch the ad'));
      await t.pump(const Duration(seconds: AdsConfig.rewardSeconds + 1));
      await settle(t);
      expect(await won, isTrue, reason: 'a missing ad blocks nobody');
      expect(find.text('The ad is coming...'), findsNothing);
    });

    test('can be made longer, up to ${AdsConfig.adFreeMaxMinutes} minutes, but not with the clock of the phone', () async {
      var now = DateTime(2026, 12, 29, 8);
      final store = Store(tempDir());
      final p = AdPolicy(store, now: () => now)..startAdFree();
      now = now.add(const Duration(minutes: 20));
      expect((p.adFreeLeft.inMinutes, p.canAddFreeTime), (40, true));
      p
        ..startAdFree()
        ..startAdFree();
      expect((p.adFreeLeft.inMinutes, p.canAddFreeTime), (160, false));
      p.startAdFree();
      expect(p.adFreeLeft.inMinutes, 160);
      await store.flush();
      expect(AdPolicy(Store(store.dir), now: () => now).adFreeLeft.inMinutes, 160, reason: 'the app was closed and opened');
      now = DateTime(2025);
      expect(p.adFree, isFalse);
    });
  });

  group('the banner', () {
    adTest('is on the five main pages and on the lists of documents', (t) async {
      await startQuietly(t);
      final banner = find.byKey(const ValueKey('ad'));
      for (var tab = 0; tab < 5; tab++) {
        app.tab.value = tab;
        await settle(t);
        expect(banner, findsOneWidget, reason: 'tab $tab');
      }
      expect(ads.banners, 1, reason: 'one for all five');
      for (final page in const [SubjectPage(level: '3AS', stream: 'SE', subject: 'math'), OfficialPage(level: '3AS'), SearchPage(), SavedPage()]) {
        t.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => page));
        await settle(t);
        expect(banner, findsOneWidget, reason: '$page');
        await closePage(t);
      }
    });

    adTest('is not under a document, on a text page or above the keyboard', (t) async {
      await startQuietly(t);
      final banner = find.byKey(const ValueKey('ad'));
      await openPaper(t, 0);
      expect(banner, findsNothing);
      ads.open!.close();
      await closePage(t);
      t.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPage()));
      await settle(t);
      expect(banner, findsNothing);
      await closePage(t);
      expect(banner, findsOneWidget);
      t.view.viewInsets = const FakeViewPadding(bottom: 600);
      await settle(t);
      expect(banner, findsNothing);
      t.view.viewInsets = FakeViewPadding.zero;
      await settle(t);
      expect(banner, findsOneWidget);
    });

    adTest('is asked for again when there was none', (t) async {
      await start(t, source: FakeAds(none: true));
      expect(find.byKey(const ValueKey('ad')), findsNothing);
      ads.none = false;
      await t.pump(const Duration(seconds: 31));
      await settle(t);
      expect(find.byKey(const ValueKey('ad')), findsOneWidget);
    });
  });

  adTest('a full-screen ad is asked for again when there was none, less and less often', (t) async {
    await start(t, source: FakeAds(none: true));
    int asked() => ads.asked.where((k) => k == full).length;
    expect(asked(), 1);
    await t.pump(const Duration(seconds: 31));
    expect(asked(), 2);
    await t.pump(const Duration(seconds: 31));
    expect(asked(), 2);
    await t.pump(const Duration(seconds: 30));
    expect(asked(), 3);
    expect([for (var i = 0; i < 7; i++) waitBeforeAskingAgain(i).inSeconds], [30, 60, 120, 240, 480, 480, 480]);
  });

  test('no text asks for support next to an ad', () {
    // Google only allows a description of the reward: https://support.google.com/admob/answer/7313578
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      if (f.path.endsWith('ad_widgets.dart')) continue;
      expect(f.readAsStringSync(), isNot(matches(RegExp('لدعم التطبيق|ادعمنا|ادعم التطبيق|soutien[st]? l|supports? (the app|us)'))), reason: f.path);
    }
  });

  test('the AdMob app id in the manifest belongs to the same publisher as the ad units', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final id = RegExp(r'ca-app-pub-(\d+)~\d+').firstMatch(manifest)!.group(1);
    final config = File('lib/ads/ads_config.dart').readAsStringSync();
    expect(config, contains("_publisher = 'ca-app-pub-$id'"));
  });
}
