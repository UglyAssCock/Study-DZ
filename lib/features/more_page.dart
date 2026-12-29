import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/app_info.dart';
import '../core/native.dart';
import '../data/reminders.dart';
import '../ui/flame.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'guide.dart';
import 'home_page.dart';
import 'info_pages.dart';
import 'levels.dart';
import 'reminder_row.dart';
import 'rewards.dart';
import 'saved_page.dart';
import 'streak_page.dart';

/// Profile, settings, help and social pages.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), s = app.settings, n = app.streak.current;
    Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 24, bottom: 10), child: SectionTitle(t));
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('حسابي', 'Mon profil', 'My profile'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Pop(
          onTap: () => editProfile(context),
          color: Brand.green,
          child: Row(children: [
            Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withOpacity(.2), shape: BoxShape.circle),
              child: Text(s.girl ? '👧🏻' : '👦🏻', textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 34, height: 1.2)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name.isEmpty ? app.tr('أضف اسمك', 'Ajoute ton nom', 'Add your name') : s.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white)),
                Text(levelLabel(s.level, s.stream, app.lang), style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w500, color: Colors.white)),
              ]),
            ),
            const Icon(Icons.edit_rounded, color: Colors.white),
          ]),
        ),
        const SizedBox(height: 12),
        Pop(
          onTap: () => openPage(context, const StreakPage()),
          color: look.wash(Brand.flame),
          edge: Brand.flame.withOpacity(.5),
          child: Row(children: [
            Flame(size: 42, on: app.streak.doneToday),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n == 0 ? app.tr('ابدأ سلسلتك اليوم', 'Commence ta série', 'Start your streak') : app.tr('سلسلة ${countDays(n, 'ar')}', 'Série de ${countDays(n, 'fr')}', '${countDays(n, 'en')} streak'),
                    style: const TextStyle(fontSize: 17.5, height: 1.35, fontWeight: FontWeight.w800)),
                Text(app.tr('الهدف اليومي: ${app.streak.goalMinutes} دقيقة', 'Objectif : ${app.streak.goalMinutes} min par jour', 'Daily goal: ${app.streak.goalMinutes} min'),
                    style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: look.soft)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: look.soft),
          ]),
        ),
        const SizedBox(height: 12),
        const ReminderRow(),
        if (app.ads.ready) ...[
          title(app.tr('مكافآت', 'Récompenses', 'Rewards')),
          const AdFreeCard(),
          if (app.streak.canGetFreeze) const Padding(padding: EdgeInsets.only(top: 12), child: FreezeCard()),
        ],
        title(app.tr('تابعنا', 'Suis-nous', 'Follow us')),
        Row(children: [
          Expanded(child: PopButton('Facebook', icon: Icons.facebook, color: const Color(0xFF1566D6), onTap: () => openLink(context, facebookUrl))),
          const SizedBox(width: 12),
          Expanded(child: PopButton('TikTok', icon: Icons.tiktok, color: Color(look.dark ? 0xFF3B3B44 : 0xFF1B1B1F), onTap: () => openLink(context, tiktokUrl))),
        ]),
        title(app.tr('الإعدادات', 'Réglages', 'Settings')),
        Pop(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.tr('اللغة', 'Langue', 'Language'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (code, label) in const [('ar', 'العربية'), ('fr', 'Français'), ('en', 'English')])
                PopChip(label, selected: app.lang == code, onTap: () => s.update((s) => s.lang = code)),
            ]),
            const SizedBox(height: 16),
            Text(app.tr('المظهر', 'Apparence', 'Theme'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (code, label, icon) in [
                ('system', app.tr('تلقائي', 'Système', 'System'), Icons.brightness_auto_rounded),
                ('light', app.tr('فاتح', 'Clair', 'Light'), Icons.light_mode_rounded),
                ('dark', app.tr('داكن', 'Sombre', 'Dark'), Icons.dark_mode_rounded),
              ])
                PopChip(label, icon: icon, selected: s.theme == code, onTap: () => s.update((s) => s.theme = code)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        _Rows([
          _Row(
            Icons.logout_rounded,
            app.tr('السؤال قبل الخروج', 'Confirmer avant de quitter', 'Ask before leaving'),
            () => s.update((s) => s.confirmExit = !s.confirmExit),
            trailing: ExcludeSemantics(child: IgnorePointer(child: Switch(value: s.confirmExit, onChanged: (_) {}))),
          ),
          _Row(Icons.offline_pin_rounded, app.tr('الملفات المحفوظة في هاتفي', 'Fichiers hors ligne', 'Files on my phone'), () => openPage(context, const SavedPage(tab: 2))),
          if (app.ads.privacyOptions) _Row(Icons.privacy_tip_rounded, app.tr('خيارات خصوصية الإعلانات', 'Choix de confidentialité des pubs', 'Ad privacy options'), app.ads.showPrivacyOptions),
        ]),
        title(app.tr('المساعدة', 'Aide', 'Help')),
        _Rows([
          _Row(Icons.lightbulb_rounded, app.tr('دليل الاستخدام', 'Guide', 'How it works'), () => showGuide(context)),
          _Row(Icons.star_rounded, app.tr('قيّم التطبيق', 'Noter l\'application', 'Rate the app'), () async {
            if (!await Native.rateApp() && context.mounted) {
              toast(context, app.tr('تعذّر فتح Google Play', 'Google Play indisponible', 'Google Play could not be opened'));
            }
          }),
          _Row(Icons.info_rounded, app.tr('من نحن والمصادر', 'À propos et sources', 'About and sources'), () => openPage(context, const AboutPage())),
          _Row(Icons.shield_rounded, app.tr('سياسة الخصوصية', 'Politique de confidentialité', 'Privacy policy'), () => openPage(context, const PrivacyPage())),
        ]),
        const SizedBox(height: 18),
        Text('Study DZ $appVersion', textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: look.soft)),
      ]),
    );
  }
}

class _Row {
  const _Row(this.icon, this.text, this.onTap, {this.trailing});
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final Widget? trailing;
}

class _Rows extends StatelessWidget {
  const _Rows(this.rows);
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Pop(
      padding: EdgeInsets.zero,
      child: Column(children: [
        for (final (i, r) in rows.indexed) ...[
          if (i > 0) const Divider(),
          Semantics(
            button: true,
            child: InkWell(
              onTap: r.onTap,
              borderRadius: BorderRadius.circular(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 10, 6),
                  child: Row(children: [
                    Icon(r.icon, color: look.accent, size: 25),
                    const SizedBox(width: 13),
                    Expanded(child: Text(r.text, style: const TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w700))),
                    r.trailing ?? Icon(Icons.chevron_right_rounded, color: look.soft),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Name, picture and school year.
Future<void> editProfile(BuildContext context) async {
  final app = App.read(context), name = TextEditingController(text: app.settings.name);
  var girl = app.settings.girl;
  final save = await showSheet<bool>(
    context,
    (c) => StatefulBuilder(
      builder: (c, set) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.tr('معلوماتي', 'Mon profil', 'My profile'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final g in const [false, true]) ...[
              if (g) const SizedBox(width: 14),
              Pop(
                onTap: () => set(() => girl = g),
                selected: girl == g,
                label: g ? app.tr('تلميذة', 'Élève (fille)', 'Girl') : app.tr('تلميذ', 'Élève (garçon)', 'Boy'),
                color: girl == g ? Brand.green : null,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                child: Text(g ? '👧🏻' : '👦🏻', style: const TextStyle(fontSize: 36, height: 1.25)),
              ),
            ],
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            decoration: InputDecoration(counterText: '', labelText: app.tr('الاسم', 'Nom', 'Name'), prefixIcon: const Icon(Icons.badge_outlined)),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: app.settings,
            builder: (c, _) => PopButton(levelLabel(app.settings.level, app.settings.stream, app.lang), icon: Icons.school_rounded, color: Look.of(c).card, textColor: Look.of(c).ink, onTap: () => changeMyLevel(c)),
          ),
          const SizedBox(height: 18),
          PopButton(app.tr('حفظ', 'Enregistrer', 'Save'), onTap: () => Navigator.pop(c, true)),
        ]),
      ),
    ),
  );
  if (save == true) {
    app.settings.update((s) {
      s.name = name.text.trim();
      s.girl = girl;
    });
  }
}
