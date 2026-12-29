import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/ads/ad_policy.dart';
import 'package:study_dz/ads/ads_config.dart';
import 'package:study_dz/core/store.dart';

import 'support.dart';

void main() {
  late DateTime now;
  late Store store;
  AdPolicy policy({bool existing = true, bool? child = false}) => AdPolicy(store, now: () => now, existingUser: existing)..child = child;

  setUp(() {
    now = DateTime(2026, 12, 29, 8);
    store = Store(tempDir());
  });

  /// Closes a document every five minutes, from 8:00 to 20:30 by default, and counts the full-screen ads.
  int dayOfReading(AdPolicy p, {int documents = 150}) {
    var ads = 0;
    for (var i = 0; i < documents; i++) {
      now = now.add(const Duration(minutes: 5));
      if (p.documentClosed()) {
        p.shown();
        ads++;
      }
    }
    return ads;
  }

  test('no ad of any kind before the level is known', () {
    final p = policy(child: null);
    expect(p.banners, isFalse);
    expect(dayOfReading(p), 0);
    expect(p.returned(const Duration(hours: 5)), isFalse);
  });

  test('a new student has a quiet first day', () {
    final p = policy(existing: false);
    expect(dayOfReading(p), 0);
    now = DateTime(2026, 12, 30, 9);
    expect(dayOfReading(p), greaterThan(0));
  });

  test('daily limits: ${AdsConfig.fullScreenPerDay} for high school, ${AdsConfig.fullScreenPerDayChildren} for children', () {
    expect(dayOfReading(policy()), AdsConfig.fullScreenPerDay);
    now = DateTime(2026, 12, 30, 8);
    expect(dayOfReading(policy(child: true)), AdsConfig.fullScreenPerDayChildren);
  });

  test('three documents and five minutes between two ads', () {
    final p = policy();
    expect([p.documentClosed(), p.documentClosed(), p.documentClosed()], [false, false, true]);
    p.shown();
    now = now.add(const Duration(minutes: 4));
    expect([for (var i = 0; i < 5; i++) p.documentClosed()], everyElement(isFalse));
    now = now.add(const Duration(minutes: 1));
    expect(p.documentClosed(), isTrue);
  });

  test('the limits survive a restart of the app', () async {
    dayOfReading(policy());
    await store.flush();
    store = Store(store.dir);
    expect(dayOfReading(policy(), documents: 30), 0, reason: 'still the same day');
  });

  test('the "welcome back" ad is rare and never for children', () {
    const away = Duration(minutes: 31);
    expect(policy(child: true).returned(away), isFalse);
    final p = policy();
    expect(p.returned(const Duration(minutes: 5)), isFalse);
    expect(p.returned(away), isTrue);
    p.shown(appOpen: true);
    now = now.add(const Duration(hours: 10));
    expect(p.returned(away), isFalse);
    now = now.add(const Duration(hours: 15));
    expect(p.returned(away), isTrue);
  });

  test('an ad-free session hides everything and then ends', () {
    final p = policy()..startAdFree();
    expect((p.adFree, p.banners), (true, false));
    expect([for (var i = 0; i < 9; i++) p.documentClosed()], everyElement(isFalse));
    now = now.add(const Duration(minutes: AdsConfig.adFreeMinutes));
    expect((p.adFree, p.banners), (false, true));
  });

  test('a second ad makes the session longer, up to ${AdsConfig.adFreeMaxMinutes} minutes', () {
    final p = policy()..startAdFree();
    now = now.add(const Duration(minutes: 20));
    expect((p.adFreeLeft.inMinutes, p.canAddFreeTime), (40, true));
    p.startAdFree();
    expect(p.adFreeLeft.inMinutes, 100);
    p.startAdFree();
    expect((p.adFreeLeft.inMinutes, p.canAddFreeTime), (160, false));
    p.startAdFree();
    expect(p.adFreeLeft.inMinutes, 160);
  });

  test('no full-screen ad right after an ad the student chose to watch', () {
    final p = policy();
    p.documentClosed();
    p.documentClosed();
    p.rewardWatched();
    expect(p.documentClosed(), isFalse);
    now = now.add(const Duration(minutes: AdsConfig.minutesBetweenFullScreen));
    expect([p.documentClosed(), p.documentClosed()], [false, true]);
    expect(dayOfReading(p), AdsConfig.fullScreenPerDay, reason: 'it does not count as one of them');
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
