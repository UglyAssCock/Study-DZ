import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/curriculum.dart';
import 'ad_policy.dart';
import 'ads_config.dart';

/// Talks to Google's ads SDK.
///
/// * Nothing is requested before the student has chosen a level, because the age group is unknown.
/// * Primary and middle school: requests are marked as child-directed, which turns off personalised
///   ads. High school: Google's consent form is shown first where the law requires it.
/// * Every ad is limited to content rated G (suitable for everyone).
class Ads extends ChangeNotifier {
  Ads(this.policy);

  final AdPolicy policy;
  static final bool _supported = !kIsWeb && Platform.isAndroid;

  bool _ready = false, _initialised = false, _starting = false, _showing = false;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  AppOpenAd? _appOpen;
  DateTime? _appOpenAt, _leftAt;
  Timer? _freeTimer;
  bool _loadingInterstitial = false, _loadingRewarded = false, _loadingAppOpen = false;

  /// True when Google asks for a permanent "privacy options" button.
  bool privacyOptions = false;

  /// Ads may be requested now.
  bool get ready => _ready;

  /// Changes with the age group, so banners loaded for another group are replaced.
  int generation = 0;

  Future<void> setLevel(String level) async {
    final child = levelOf(level).cycle != Cycle.high;
    if (!_supported || _starting || (policy.child == child && _ready)) {
      policy.child = child;
      return;
    }
    policy.child = child;
    _starting = true;
    _ready = false;
    _dropLoaded();
    try {
      // This has to happen before the SDK starts and before any ad is requested.
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(
        maxAdContentRating: MaxAdContentRating.g,
        tagForChildDirectedTreatment: child ? TagForChildDirectedTreatment.yes : TagForChildDirectedTreatment.no,
        tagForUnderAgeOfConsent: child ? TagForUnderAgeOfConsent.yes : TagForUnderAgeOfConsent.unspecified,
      ));
      if (child || await _askConsent()) {
        if (!_initialised) {
          await MobileAds.instance.initialize();
          _initialised = true;
        }
        _ready = true;
        generation++;
        _loadInterstitial();
        _loadRewarded();
        _loadAppOpen();
      }
    } catch (_) {
      // Without ads the app simply works without ads.
    } finally {
      _starting = false;
      notifyListeners();
    }
    // The level was changed while this was running.
    if (policy.child != child) unawaited(setLevel(level));
  }

  /// Google's consent form. It appears only in the countries where it is required.
  Future<bool> _askConsent() async {
    final info = ConsentInformation.instance;
    final done = Completer<void>();
    info.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: false),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        if (!done.isCompleted) done.complete();
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future.timeout(const Duration(minutes: 5), onTimeout: () {});
    privacyOptions = await info.getPrivacyOptionsRequirementStatus() == PrivacyOptionsRequirementStatus.required;
    return info.canRequestAds();
  }

  void showPrivacyOptions() {
    if (_supported) ConsentForm.showPrivacyOptionsForm((_) {});
  }

  void startAdFree() {
    policy.startAdFree();
    notifyListeners();
    _freeTimer?.cancel();
    _freeTimer = Timer(policy.adFreeLeft + const Duration(seconds: 1), notifyListeners);
  }

  // ---- Full-screen ads ---------------------------------------------------------------------------

  /// A document was closed: the only moment at which a full-screen ad can appear by itself.
  void documentClosed() {
    if (!policy.documentClosed() || _showing) return;
    final ad = _interstitial;
    if (ad == null) return _loadInterstitial();
    _interstitial = null;
    policy.shown();
    _showing = true;
    ad.fullScreenContentCallback = _callback((ad) => ad.dispose(), _loadInterstitial);
    ad.show();
  }

  void left() => _leftAt = DateTime.now();

  /// The app is visible again. [busy] is true while a document is open.
  void returned({required bool busy}) {
    final left = _leftAt;
    _leftAt = null;
    if (left == null || busy || _showing) return;
    final ad = _appOpen, at = _appOpenAt;
    if (ad == null || at == null) return _loadAppOpen();
    if (DateTime.now().difference(at).inHours >= 4) {
      ad.dispose();
      _appOpen = null;
      return _loadAppOpen();
    }
    if (!policy.returned(DateTime.now().difference(left))) return;
    _appOpen = null;
    policy.shown(appOpen: true);
    _showing = true;
    ad.fullScreenContentCallback = _callback((ad) => ad.dispose(), _loadAppOpen);
    ad.show();
  }

  /// Plays a rewarded ad. True when the reward was earned, or when there is no ad to show: a student
  /// without a connection is never blocked by a missing ad. During an ad-free session everything is
  /// free, except [always] what makes the session longer.
  Future<bool> reward({bool always = false}) async {
    final ad = _rewarded;
    if (policy.adFree && !always) return true;
    if (ad == null) {
      _loadRewarded();
      return true;
    }
    _rewarded = null;
    var earned = false;
    final closed = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _showing = false;
        policy.rewardWatched();
        _loadRewarded();
        closed.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _showing = false;
        _loadRewarded();
        closed.complete(true);
      },
    );
    _showing = true;
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    return closed.future;
  }

  FullScreenContentCallback<T> _callback<T>(void Function(T ad) dispose, void Function() reload) {
    void over(T ad) {
      dispose(ad);
      _showing = false;
      reload();
    }

    return FullScreenContentCallback<T>(
      onAdDismissedFullScreenContent: over,
      onAdFailedToShowFullScreenContent: (ad, _) => over(ad),
    );
  }

  void _loadInterstitial() {
    if (!_ready || _loadingInterstitial || _interstitial != null) return;
    _loadingInterstitial = true;
    final g = generation;
    InterstitialAd.load(
      adUnitId: AdsConfig.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          g == generation ? _interstitial = ad : ad.dispose();
        },
        onAdFailedToLoad: (_) => _loadingInterstitial = false,
      ),
    );
  }

  void _loadRewarded() {
    if (!_ready || _loadingRewarded || _rewarded != null) return;
    _loadingRewarded = true;
    final g = generation;
    RewardedAd.load(
      adUnitId: AdsConfig.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          g == generation ? _rewarded = ad : ad.dispose();
        },
        onAdFailedToLoad: (_) => _loadingRewarded = false,
      ),
    );
  }

  void _loadAppOpen() {
    if (!_ready || policy.child != false || _loadingAppOpen || _appOpen != null) return;
    if (AdsConfig.hoursBetweenAppOpen == 0) return;
    _loadingAppOpen = true;
    final g = generation;
    AppOpenAd.load(
      adUnitId: AdsConfig.appOpen,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAppOpen = false;
          if (g != generation) {
            ad.dispose();
            return;
          }
          _appOpen = ad;
          _appOpenAt = DateTime.now();
        },
        onAdFailedToLoad: (_) => _loadingAppOpen = false,
      ),
    );
  }

  void _dropLoaded() {
    generation++;
    _interstitial?.dispose();
    _rewarded?.dispose();
    _appOpen?.dispose();
    _interstitial = null;
    _rewarded = null;
    _appOpen = null;
  }
}
