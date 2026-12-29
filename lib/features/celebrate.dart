import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app.dart';
import '../data/reminders.dart';
import '../data/streak.dart';
import '../ui/fennec.dart';
import '../ui/flame.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Shown once a day, when the student reaches the daily goal.
Future<void> celebrate(BuildContext context, StudyResult result) {
  HapticFeedback.heavyImpact();
  return showGeneralDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => _Celebration(result),
    transitionBuilder: (_, a, __, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: easeOutStrong), child: child),
  );
}

class _Celebration extends StatelessWidget {
  const _Celebration(this.result);
  final StudyResult result;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), n = result.streak;
    final title = result.milestone
        ? app.tr('إنجاز رائع: ${countDays(n, 'ar')} متتالية!', 'Bravo : ${countDays(n, 'fr')} d\'affilée !', 'Amazing: ${countDays(n, 'en')} in a row!')
        : n == 1
            ? app.tr('بداية موفقة!', 'Beau départ !', 'Great start!')
            : app.tr('${countDays(n, 'ar')} متتالية!', '${countDays(n, 'fr')} d\'affilée !', '${countDays(n, 'en')} in a row!');
    return Scaffold(
      backgroundColor: Brand.green,
      body: Stack(fit: StackFit.expand, children: [
        const CustomPaint(painter: TilePattern(Color(0x14FFFFFF))),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Fennec(size: 148, mood: Mood.cheer, cap: result.milestone),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Flame(size: 62),
                    const SizedBox(width: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: calm(context) ? n.toDouble() : (n - 1).toDouble(), end: n.toDouble()),
                      duration: const Duration(milliseconds: 700),
                      curve: easeOutStrong,
                      builder: (_, v, __) => Text('${v.round()}', style: const TextStyle(fontSize: 72, height: 1.1, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ]),
                  Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, height: 1.35, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                    app.tr('حققت هدف اليوم: ${app.streak.goalMinutes} دقيقة مراجعة.', 'Objectif du jour atteint : ${app.streak.goalMinutes} minutes.', 'Daily goal reached: ${app.streak.goalMinutes} minutes.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, height: 1.5, color: Colors.white.withOpacity(.92)),
                  ),
                  const SizedBox(height: 22),
                  const WeekRow(onDark: true),
                  if (result.wonFreeze) ...[
                    const SizedBox(height: 20),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.ac_unit_rounded, color: Color(0xFFA9DCFF)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          app.tr('ربحت تجميداً: يحمي سلسلتك إذا فاتك يوم.', 'Tu gagnes un gel : il protège ta série si tu rates un jour.', 'You won a freeze: it protects your streak if you miss a day.'),
                          style: const TextStyle(fontSize: 15, height: 1.45, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ]),
                  ],
                  const SizedBox(height: 28),
                  PopButton(app.tr('متابعة', 'Continuer', 'Continue'), color: Brand.gold, onTap: () => Navigator.pop(context)),
                ]),
              ),
            ),
          ),
        ),
        Confetti(pieces: result.milestone ? 140 : 60),
      ]),
    );
  }
}
