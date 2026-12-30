import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/native.dart';
import 'ad_source.dart';
import 'ads_config.dart';

/// The ads of Google AdMob. Everything that touches Google's library is in this file.
class GoogleAds extends AdSource {
  const GoogleAds();

  @override
  bool get supported => !kIsWeb && Platform.isAndroid;

  @override
  Future<void> start() => MobileAds.instance.initialize();

  @override
  Future<bool> online() => Native.online();

  @override
  Future<FullAd?> load(AdKind kind) {
    final done = Completer<FullAd?>();
    const request = AdRequest();
    void none(LoadAdError _) => done.complete();
    final asked = switch (kind) {
      AdKind.appOpen => AppOpenAd.load(
          adUnitId: AdsConfig.appOpen,
          request: request,
          adLoadCallback: AppOpenAdLoadCallback(
            onAdLoaded: (ad) => done.complete(_Full(ad, (events, _) => (ad..fullScreenContentCallback = events).show())),
            onAdFailedToLoad: none,
          ),
        ),
      AdKind.interstitial => InterstitialAd.load(
          adUnitId: AdsConfig.interstitial,
          request: request,
          adLoadCallback: InterstitialAdLoadCallback(
            onAdLoaded: (ad) => done.complete(_Full(ad, (events, _) => (ad..fullScreenContentCallback = events).show())),
            onAdFailedToLoad: none,
          ),
        ),
      AdKind.rewarded => RewardedAd.load(
          adUnitId: AdsConfig.rewarded,
          request: request,
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: (ad) => done.complete(
              _Full(ad, (events, earned) => (ad..fullScreenContentCallback = events).show(onUserEarnedReward: (_, __) => earned())),
            ),
            onAdFailedToLoad: none,
          ),
        ),
    };
    return asked.then((_) => done.future);
  }

  @override
  Future<Strip?> banner(int width) async {
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width) ?? AdSize.banner;
    final done = Completer<Strip?>();
    final ad = BannerAd(
      adUnitId: AdsConfig.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        // Both are called again whenever Google changes the ad inside the banner.
        onAdLoaded: (ad) => done.isCompleted ? null : done.complete(_Banner(ad as BannerAd)),
        onAdFailedToLoad: (ad, _) {
          if (done.isCompleted) return;
          ad.dispose();
          done.complete();
        },
      ),
    );
    await ad.load();
    return done.future;
  }
}

class _Full<T extends Ad> extends FullAd {
  _Full(this._ad, this._show);
  final T _ad;
  final Future<void> Function(FullScreenContentCallback<T> events, void Function() earned) _show;

  @override
  Future<bool> show(void Function() visible) async {
    final closed = Completer<bool>();
    var earned = false;
    void end(bool result) => closed.isCompleted ? null : closed.complete(result);
    await _show(
      FullScreenContentCallback<T>(
        onAdShowedFullScreenContent: (_) => visible(),
        onAdDismissedFullScreenContent: (_) => end(earned),
        onAdFailedToShowFullScreenContent: (_, __) => end(true),
      ),
      () => earned = true,
    );
    return closed.future;
  }

  @override
  void dispose() => _ad.dispose();
}

class _Banner extends Strip {
  _Banner(this._ad);
  final BannerAd _ad;

  @override
  Size get size => Size(_ad.size.width.toDouble(), _ad.size.height.toDouble());

  @override
  Widget get view => AdWidget(ad: _ad);

  @override
  void dispose() => _ad.dispose();
}
