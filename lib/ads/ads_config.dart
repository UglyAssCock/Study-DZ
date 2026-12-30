import 'package:flutter/foundation.dart';

/// Every number that decides how often ads appear. Fewer ads mean less income.
class AdsConfig {
  /// Banner at the bottom of the pages. There is none during the first set-up or under an open document.
  static const banners = true;

  /// Full-screen ad when the app starts. The start screen waits this long for it, then the app opens
  /// without it. 0 turns it off.
  static const startSeconds = 5;

  /// The same ad when the student comes back after this long in another app, unless a document is open.
  /// 0 turns it off.
  static const minutesAway = 10;

  /// One full-screen ad per document: when it opens or, if none was ready, when it is closed.
  static const documents = true;

  /// Full-screen ad the first time the calculator is opened after the app has started.
  static const calculator = true;

  /// Shortest time between two full-screen ads.
  static const secondsBetween = 30;

  /// Length of the ad-free session a student can win by watching one ad, and how long it can become
  /// when they choose to watch another one before it ends.
  static const adFreeMinutes = 60;
  static const adFreeMaxMinutes = 180;

  /// How long a student waits for the ad of a reward. If none comes, the reward is given without it.
  static const rewardSeconds = 8;

  /// Google's test ads: always in debug builds, and in `flutter build apk --dart-define=TEST_ADS=true`.
  /// Use such a build on your own phone, because tapping your own real ads can get the account banned.
  static const testAds = bool.fromEnvironment('TEST_ADS') || kDebugMode;

  static const _publisher = 'ca-app-pub-7333057565331280';
  static const _tests = 'ca-app-pub-3940256099942544';
  static const banner = testAds ? '$_tests/9214589741' : '$_publisher/1755409026';
  static const interstitial = testAds ? '$_tests/1033173712' : '$_publisher/1489309001';
  static const appOpen = testAds ? '$_tests/9257395921' : '$_publisher/2070389782';
  static const rewarded = testAds ? '$_tests/5224354917' : '$_publisher/9286322795';
}
