import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/app.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'ads_config.dart';

/// Banner for the bottom of a screen. Takes no space until an ad has really arrived.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  int _generation = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ads = App.of(context).ads;
    if (!ads.ready || !ads.policy.banners || _generation == ads.generation) return;
    _generation = ads.generation;
    _load(MediaQuery.sizeOf(context).width.truncate());
  }

  Future<void> _load(int width) async {
    _ad?.dispose();
    _ad = null;
    _loaded = false;
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (!mounted) return;
    _ad = BannerAd(
      adUnitId: AdsConfig.banner,
      size: size ?? AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    // Never above the keyboard, where it would be tapped by mistake. The ad is kept for when the keyboard closes.
    if (ad == null || !_loaded || Keyboard.isOpen(context) || !App.of(context).ads.policy.banners) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        width: double.infinity,
        height: ad.size.height.toDouble(),
        // An ad that nobody sees, on a hidden tab, must not run.
        child: TickerMode.of(context)
            ? Center(child: SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad)))
            : null,
      ),
    );
  }
}

/// Offers something in exchange for a short ad. The student always chooses, and gets it for free during
/// an ad-free session (unless [always]) or when no ad is available.
///
/// Google's rules (https://support.google.com/admob/answer/7313578): [title] and [body] say what the
/// student gets and that an ad has to be watched. Nothing else may push them, such as "support the app".
Future<bool> offerForAd(BuildContext context, {required String title, required String body, String? button, bool always = false}) async {
  final app = App.read(context);
  if (app.ads.policy.adFree && !always) return true;
  final yes = await showSheet<bool>(
    context,
    (c) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.35, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: Look.of(c).soft)),
        const SizedBox(height: 18),
        PopButton(button ?? app.tr('شاهد الإعلان', 'Voir la publicité', 'Watch the ad'),
            icon: Icons.play_circle_fill_rounded, color: Brand.gold, onTap: () => Navigator.pop(c, true)),
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.tr('ليس الآن', 'Pas maintenant', 'Not now'))),
      ]),
    ),
  );
  if (yes != true) return false;
  final earned = await app.ads.reward(always: always);
  if (!earned && context.mounted) {
    toast(context, app.tr('أُغلق الإعلان قبل نهايته', 'La publicité a été fermée trop tôt', 'The ad was closed before the end'));
  }
  return earned;
}
