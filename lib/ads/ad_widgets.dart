import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'ad_source.dart';
import 'ads.dart';

/// Banner for the bottom of a page. Takes no space until an ad has really arrived.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key, this.last = true});

  /// Nothing is under it, so it leaves room for the phone's own buttons.
  final bool last;

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  Strip? _strip;
  Timer? _again;
  int _asked = 0, _failed = 0;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    final ads = App.of(context).ads, width = MediaQuery.sizeOf(context).width.truncate();
    // Nothing is loaded for a page that nobody sees. The banner is replaced when the phone is turned.
    if (_loading || !ads.ready || !ads.policy.banners || !TickerMode.of(context) || (_strip != null && _asked == width)) return;
    _again?.cancel();
    _loading = true;
    _asked = width;
    Strip? strip;
    try {
      strip = await ads.source.banner(width);
    } catch (_) {}
    _loading = false;
    if (!mounted) {
      strip?.dispose();
    } else if (strip == null) {
      _again = Timer(waitBeforeAskingAgain(_failed++), () {
        if (mounted) _load();
      });
    } else {
      final old = _strip;
      _failed = 0;
      setState(() => _strip = strip);
      WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
    }
  }

  @override
  void dispose() {
    _again?.cancel();
    _strip?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strip = _strip, look = Look.of(context);
    // Never above the keyboard, where it would be tapped by mistake. The ad is kept for when the keyboard closes.
    if (strip == null || Keyboard.isOpen(context) || !App.of(context).ads.policy.banners) return const SizedBox.shrink();
    return DecoratedBox(
      // A line and some room, so that nobody touches the ad when they want to touch the page.
      decoration: BoxDecoration(color: look.card, border: Border(top: BorderSide(color: look.line, width: 2))),
      child: SafeArea(
        top: false,
        bottom: widget.last,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SizedBox(
            width: double.infinity,
            height: strip.size.height,
            // An ad under another page must not run.
            child: TickerMode.of(context) ? Center(child: SizedBox.fromSize(key: ObjectKey(strip), size: strip.size, child: strip.view)) : null,
          ),
        ),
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
  if (yes != true || !context.mounted) return false;
  if (!app.ads.rewardReady) await _wait(context, app);
  final earned = await app.ads.reward(always: always);
  if (!earned && context.mounted) {
    toast(context, app.tr('أُغلق الإعلان قبل نهايته', 'La publicité a été fermée trop tôt', 'The ad was closed before the end'));
  }
  return earned;
}

/// Shows that the ad is on its way.
Future<void> _wait(BuildContext context, App app) async {
  final nav = Navigator.of(context, rootNavigator: true);
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          const SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 16),
          Expanded(child: Text(app.tr('الإعلان قادم...', 'La publicité arrive...', 'The ad is coming...'))),
        ]),
      ),
    ),
  ));
  await app.ads.rewardSoon();
  if (nav.mounted) nav.pop();
}
