import 'package:flutter/widgets.dart';

enum AdKind {
  appOpen(Duration(hours: 4)),
  interstitial(Duration(minutes: 55)),
  rewarded(Duration(minutes: 55));

  const AdKind(this.life);

  /// An ad older than this is not paid any more.
  final Duration life;
}

/// A full-screen ad that is ready to be shown, once.
abstract class FullAd {
  /// Completes when the ad is closed. True when the student has watched enough of it for a reward, or when
  /// it could not be shown. [visible] is called as soon as it covers the screen.
  Future<bool> show(void Function() visible);
  void dispose();
}

/// A banner that is ready to be shown.
abstract class Strip {
  Size get size;
  Widget get view;
  void dispose();
}

/// What the app needs from an ads library: GoogleAds in the app, something simpler in the tests.
abstract class AdSource {
  const AdSource();

  /// False where there are no ads at all.
  bool get supported;

  Future<void> start();

  /// The phone has a connection.
  Future<bool> online();

  /// Null when there is no ad now.
  Future<FullAd?> load(AdKind kind);
  Future<Strip?> banner(int width);
}
