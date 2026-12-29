import 'package:flutter/foundation.dart';

/// Every number that decides how often ads appear. Smaller limits mean fewer ads and less income.
class AdsConfig {
  /// Banners at the bottom of the library and calculator screens.
  static const banners = true;

  /// A full-screen ad can only appear when a document is closed, and only when all of these allow it.
  static const documentsBetweenFullScreen = 3;
  static const minutesBetweenFullScreen = 5;
  static const fullScreenPerDay = 6;

  /// The same limit for primary and middle school. 0 turns them off for children.
  static const fullScreenPerDayChildren = 2;

  /// No full-screen ads during a student's first hours with the app.
  static const quietFirstHours = 24;

  /// "Welcome back" ad (high school only): at most one in this many hours, and only after the app has
  /// been in the background for a while. 0 turns it off.
  static const hoursBetweenAppOpen = 24;
  static const minutesAwayBeforeAppOpen = 30;

  /// Length of the ad-free session a student can win by watching one ad, and how long it can become
  /// when they choose to watch another one before it ends.
  static const adFreeMinutes = 60;
  static const adFreeMaxMinutes = 180;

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
