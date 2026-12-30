import 'package:flutter/material.dart';

import '../ads/ads_config.dart';
import '../core/app.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Shown for a few seconds when the app starts, while its ad is on the way.
class StartPage extends StatelessWidget {
  const StartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context);
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Fennec(size: 168, mood: Mood.cheer, cap: true),
          const SizedBox(height: 14),
          Text('Study DZ', textDirection: TextDirection.ltr, style: TextStyle(fontSize: 36, height: 1.2, fontWeight: FontWeight.w800, color: look.onWash(Brand.green))),
          const SizedBox(height: 26),
          Semantics(
            label: app.tr('جارٍ فتح التطبيق', 'Ouverture de l\'application', 'Opening the app'),
            child: SizedBox(width: 168, child: calm(context) ? null : const _Filling()),
          ),
        ]),
      ),
    );
  }
}

/// A bar that shows how much longer this can take at most.
class _Filling extends StatelessWidget {
  const _Filling();

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ColoredBox(
          color: Look.of(context).line,
          child: SizedBox(
            height: 10,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(seconds: AdsConfig.startSeconds),
              builder: (_, v, __) => FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: v,
                child: const DecoratedBox(decoration: BoxDecoration(color: Brand.greenBright, borderRadius: BorderRadius.all(Radius.circular(10)))),
              ),
            ),
          ),
        ),
      );
}
