import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../ads/ads_config.dart';
import '../core/app.dart';
import '../data/reminders.dart';
import '../data/streak.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

// What a student can win by choosing to watch an ad. Nothing needed for studying is ever locked behind
// one: documents, solutions, search, the plan and the calculator stay free.

const _ice = Color(0xFF0A74A8), _calm = Color(0xFF2C5FE0);

/// One hour without ads, and one more while it lasts.
class AdFreeCard extends StatelessWidget {
  const AdFreeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), policy = app.ads.policy, left = (policy.adFreeLeft.inSeconds / 60).ceil();
    const n = AdsConfig.adFreeMinutes;
    return _RewardCard(
      icon: Icons.self_improvement_rounded,
      color: _calm,
      title: policy.adFree
          ? app.tr('بدون إعلانات لمدة $left دقيقة أخرى. ركّز!', 'Sans publicité encore $left min. Concentre-toi !', 'No ads for $left more minutes. Focus!')
          : app.tr('شاهد إعلاناً واحداً، وراجع $n دقيقة بدون إعلانات', 'Une pub, puis $n min sans publicité', 'Watch one ad, then study $n minutes without ads'),
      more: policy.adFree ? '+$n' : null,
      onTap: policy.canAddFreeTime ? () => _win(context) : null,
    );
  }

  Future<void> _win(BuildContext context) async {
    final app = App.read(context), longer = app.ads.policy.adFree;
    const n = AdsConfig.adFreeMinutes;
    final ok = await offerForAd(
      context,
      always: true,
      title: longer
          ? app.tr('ساعة أخرى بدون إعلانات', 'Encore une heure sans publicité', 'One more hour without ads')
          : app.tr('ساعة تركيز بدون إعلانات', 'Une heure sans publicité', 'One hour without ads'),
      body: longer
          ? app.tr('إعلان واحد الآن، ونضيف $n دقيقة إلى الوقت المتبقي.', 'Une pub maintenant, et $n minutes de plus sans publicité.', 'One ad now adds $n minutes to the time left.')
          : app.tr('إعلان واحد الآن، ثم لا إعلانات لمدة $n دقيقة.', 'Une pub maintenant, puis plus rien pendant $n minutes.', 'One ad now, then none for $n minutes.'),
    );
    if (ok) app.ads.startAdFree();
  }
}

/// Shown for a day or two after a streak was broken.
class LostStreakCard extends StatelessWidget {
  const LostStreakCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), lost = app.streak.lost;
    if (lost == null) return const SizedBox.shrink();
    final last = lost.missed.length >= Streak.repairDays, days = lost.days;
    return Pop(
      color: look.wash(Brand.flame),
      edge: Brand.flame.withOpacity(.5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Fennec(size: 64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.tr('انقطعت سلسلتك: ${countDays(days, 'ar')}', 'Ta série de ${countDays(days, 'fr')} s\'est arrêtée', 'Your streak of ${countDays(days, 'en')} ended'),
                  style: const TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w800)),
              Text(
                last
                    ? app.tr('فاتك يومان. يمكنك استرجاعها اليوم.', 'Deux jours manqués. Tu peux la récupérer aujourd\'hui.', 'You missed two days. You can get it back today.')
                    : app.tr('فاتك يوم أمس. يمكنك استرجاعها.', 'Tu as manqué hier. Tu peux la récupérer.', 'You missed yesterday. You can get it back.'),
                style: TextStyle(fontSize: 14.5, height: 1.45, fontWeight: FontWeight.w500, color: look.soft),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        PopButton(app.tr('استرجع السلسلة', 'Récupérer ma série', 'Get my streak back'),
            icon: Icons.play_circle_fill_rounded, color: Brand.ember, small: true, onTap: () => _repair(context, days)),
      ]),
    );
  }

  Future<void> _repair(BuildContext context, int days) async {
    final app = App.read(context);
    final ok = await offerForAd(
      context,
      title: app.tr('استرجاع سلسلة ${countDays(days, 'ar')}', 'Récupérer ta série de ${countDays(days, 'fr')}', 'Get your streak of ${countDays(days, 'en')} back'),
      body: app.tr('شاهد إعلاناً قصيراً وتعود سلسلتك كما كانت. ما فاتك يظهر باللون الأزرق في التقويم.',
          'Regarde une courte publicité et ta série revient. Les jours manqués restent en bleu dans le calendrier.',
          'Watch a short ad and your streak comes back. Missed days stay blue in the calendar.'),
    );
    if (!ok) return;
    app.streak.repair();
    if (context.mounted) {
      final n = app.streak.current;
      toast(context, app.tr('عادت سلسلتك: ${streakDays(n, 'ar')}', 'Ta série est de retour : ${streakDays(n, 'fr')}', 'Your streak is back: ${streakDays(n, 'en')}'));
    }
  }
}

/// One more freeze, before it is needed.
class FreezeCard extends StatelessWidget {
  const FreezeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context);
    if (!app.streak.canGetFreeze) return const SizedBox.shrink();
    return _RewardCard(
      icon: Icons.ac_unit_rounded,
      color: _ice,
      title: app.tr('شاهد إعلاناً واحداً، واربح تجميداً يحمي سلسلتك', 'Une pub, et un gel protège ta série', 'Watch one ad and win a freeze for your streak'),
      onTap: () => _win(context),
    );
  }

  Future<void> _win(BuildContext context) async {
    final app = App.read(context), s = app.streak;
    final ok = await offerForAd(
      context,
      title: app.tr('تجميد إضافي للسلسلة', 'Un gel de plus', 'One more freeze'),
      body: app.tr('شاهد إعلاناً قصيراً لتحصل على تجميد. إذا فاتك يوم، يُستعمل وحده وتبقى سلسلتك.',
          'Regarde une courte publicité pour gagner un gel. Si tu manques un jour, il protège ta série tout seul.',
          'Watch a short ad to win a freeze. If you miss a day, it saves your streak by itself.'),
    );
    if (!ok) return;
    s.giveFreeze();
    if (context.mounted) {
      toast(context, app.tr('أُضيف التجميد: لديك ${s.freezes} من ${Streak.maxFreezes}', 'Gel ajouté : ${s.freezes} sur ${Streak.maxFreezes}', 'Freeze added: ${s.freezes} of ${Streak.maxFreezes}'));
    }
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({required this.icon, required this.color, required this.title, required this.onTap, this.more});
  final IconData icon;
  final Color color;
  final String title;
  final String? more;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), c = look.onWash(color);
    return Pop(
      onTap: onTap,
      child: Row(children: [
        Icon(icon, size: 32, color: c),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w700))),
        if (onTap != null) ...[
          const SizedBox(width: 10),
          if (more != null) Text(more!, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c)),
          Icon(Icons.play_circle_outline_rounded, size: 28, color: c),
        ],
      ]),
    );
  }
}
