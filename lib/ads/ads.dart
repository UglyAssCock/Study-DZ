import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'ad_policy.dart';
import 'ad_source.dart';
import 'ads_config.dart';
import 'google_ads.dart';

/// Shows the full-screen ads at the right moments. How often they appear is decided in ads_config.dart.
class Ads extends ChangeNotifier {
  Ads(this.policy, {this.source = const GoogleAds()});

  final AdPolicy policy;
  final AdSource source;

  late final _appOpen = _Slot(source, AdKind.appOpen, policy.now);
  late final _interstitial = _Slot(source, AdKind.interstitial, policy.now);
  late final _rewarded = _Slot(source, AdKind.rewarded, policy.now);
  late final _slots = [_appOpen, _interstitial, _rewarded];

  bool _ready = false, _starting = false, _showing = false, _calculator = false;
  DateTime? _leftAt;
  Timer? _limit, _freeTimer;

  /// Ads exist here.
  bool get ready => _ready;

  /// The start screen is waiting for its ad.
  bool get starting => _starting;

  /// Called once, before the first screen is drawn. [welcome]: the set-up is done, so the app may open with
  /// an ad. The other ads are loaded after this one, which has only a few seconds to arrive.
  Future<void> start({required bool welcome}) async {
    if (!source.supported) return;
    _ready = true;
    _starting = welcome && AdsConfig.startSeconds > 0 && policy.fullScreen;
    if (_starting) _limit = Timer(const Duration(seconds: AdsConfig.startSeconds), _open);
    unawaited(source.start().catchError((_) {}));
    if (!_starting) return _fill();

    if (await source.online()) await _appOpen.load();
    if (!_starting) return; // Too late. The ad is kept for when the student comes back to the app.
    final ad = _leftAt == null ? _appOpen.take() : null;
    if (ad == null) return _open();
    // The app opens behind the ad as soon as the ad covers it.
    _limit?.cancel();
    _limit = Timer(const Duration(seconds: 3), _open);
    await _show(ad, _appOpen, visible: _open);
    _open();
  }

  /// Leaves the start screen.
  void _open() {
    if (!_starting) return;
    _starting = false;
    _limit?.cancel();
    notifyListeners();
    _fill();
  }

  /// Gets the next ads ready, so that they appear without waiting.
  void _fill() {
    if (!_ready || _starting || _leftAt != null) return;
    _rewarded.load();
    if (policy.adFree) return;
    _interstitial.load();
    _appOpen.load();
  }

  // ---- Moments ------------------------------------------------------------------------------------

  /// A document opens: the ad covers it while it is being downloaded. False when no ad appeared.
  bool documentOpened() => AdsConfig.documents && _interrupt();

  /// A document without an ad when it opened was closed.
  void documentClosed() {
    if (AdsConfig.documents) _interrupt();
  }

  void calculatorOpened() {
    if (AdsConfig.calculator && !_calculator) _calculator = _interrupt();
  }

  bool _interrupt() {
    if (!_ready || _showing || !policy.fullScreen) return false;
    final ad = _interstitial.take();
    if (ad == null) return false;
    unawaited(_show(ad, _interstitial));
    return true;
  }

  /// The app is no longer on the screen. A full-screen ad of ours also causes this, but then the student is
  /// still here.
  void left() {
    if (_showing) return;
    _leftAt ??= policy.now();
    for (final s in _slots) {
      s.rest();
    }
  }

  /// The app is on the screen again. [busy] is true while a document is open.
  void returned({required bool busy}) {
    final left = _leftAt;
    _leftAt = null;
    if (!_ready || _starting) return;
    if (left != null && !busy && !_showing && AdsConfig.minutesAway > 0 && policy.fullScreen && policy.now().difference(left).inMinutes >= AdsConfig.minutesAway) {
      final ad = _appOpen.take();
      if (ad != null) unawaited(_show(ad, _appOpen));
    }
    _fill();
  }

  // ---- Rewards ------------------------------------------------------------------------------------

  void startAdFree() {
    policy.startAdFree();
    notifyListeners();
    _freeTimer?.cancel();
    _freeTimer = Timer(policy.adFreeLeft + const Duration(seconds: 1), () {
      notifyListeners();
      _fill();
    });
  }

  /// The ad of a reward can start at once.
  bool get rewardReady => !_ready || _rewarded.ready;

  /// Waits a little for it.
  Future<void> rewardSoon() async {
    if (rewardReady || !await source.online()) return;
    await _rewarded.load().timeout(const Duration(seconds: AdsConfig.rewardSeconds), onTimeout: () {});
  }

  /// Plays a rewarded ad. True when the reward was earned, or when there is no ad to show: a student
  /// without a connection is never blocked by a missing ad. During an ad-free session everything is
  /// free, except [always] what makes the session longer.
  Future<bool> reward({bool always = false}) async {
    if (!_ready || (policy.adFree && !always)) return true;
    final ad = _rewarded.take();
    return ad == null || await _show(ad, _rewarded);
  }

  Future<bool> _show(FullAd ad, _Slot slot, {void Function()? visible}) async {
    _showing = true;
    policy.shown();
    try {
      return await ad.show(visible ?? () {});
    } catch (_) {
      return true;
    } finally {
      ad.dispose();
      _showing = false;
      policy.shown(); // The pause between two ads starts when the first one is closed.
      unawaited(slot.load());
    }
  }

  @override
  void dispose() {
    _limit?.cancel();
    _freeTimer?.cancel();
    for (final s in _slots) {
      s.rest();
    }
    super.dispose();
  }
}

/// Keeps one ad ready. When none can be had, it asks again later, each time after a longer rest.
class _Slot {
  _Slot(this._source, this._kind, this._now);
  final AdSource _source;
  final AdKind _kind;
  final DateTime Function() _now;

  FullAd? _ad;
  DateTime? _at;
  Future<void>? _loading;
  Timer? _again;
  int _failed = 0;

  bool get ready => _ad != null && _now().difference(_at!).abs() < _kind.life;

  /// Completes when an ad is there or when there is none.
  Future<void> load() => _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    if (ready) return;
    _again?.cancel();
    _ad?.dispose();
    _ad = null;
    FullAd? ad;
    try {
      ad = await _source.load(_kind);
    } catch (_) {}
    if (ad != null) {
      _ad = ad;
      _at = _now();
      _failed = 0;
    } else {
      _again = Timer(waitBeforeAskingAgain(_failed++), load);
    }
  }

  /// The ad, if one is ready. It can be shown only once.
  FullAd? take() {
    if (!ready) {
      load();
      return null;
    }
    final ad = _ad;
    _ad = null;
    return ad;
  }

  /// Nothing is loaded while the app is not on the screen.
  void rest() => _again?.cancel();
}

/// 30 seconds after the first failure, then 1, 2, 4 and at most 8 minutes.
Duration waitBeforeAskingAgain(int failures) => Duration(seconds: 30 << math.min(failures, 4));
