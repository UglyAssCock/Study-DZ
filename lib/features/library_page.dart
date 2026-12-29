import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/curriculum.dart';
import '../data/library.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'home_page.dart';
import 'levels.dart';
import 'saved_page.dart';
import 'search_page.dart';

/// Every level and subject, the official exams and the search.
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  /// Set when the student looks at another level than their own.
  (String, String)? _other;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), s = app.settings;
    final (level, stream) = _other ?? (s.level, s.stream);
    final mine = level == s.level && stream == s.stream;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.tr('المكتبة', 'Bibliothèque', 'Library')),
        actions: [
          IconButton(
            tooltip: app.tr('تحديث قائمة الملفات', 'Actualiser la liste', 'Refresh the list'),
            onPressed: app.library.syncing ? null : () => _refresh(context),
            icon: app.library.syncing
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 3))
                : const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Pop(
          onTap: () => openPage(context, const SearchPage()),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            Icon(Icons.search_rounded, color: look.accent, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                app.tr('ابحث عن مادة، موضوع، ثانوية، سنة…', 'Matière, thème, lycée, année…', 'Subject, topic, school, year…'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: look.soft),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          for (final (i, (icon, text, color)) in [
            (Icons.favorite_rounded, app.tr('المفضلة', 'Favoris', 'Favourites'), const Color(0xFFD6336C)),
            (Icons.history_rounded, app.tr('الأخيرة', 'Récents', 'Recent'), const Color(0xFF2C5FE0)),
            (Icons.offline_pin_rounded, app.tr('في هاتفي', 'Hors ligne', 'Offline'), Brand.green),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Pop(
                onTap: () => openPage(context, SavedPage(tab: i)),
                color: look.wash(color),
                edge: look.onWash(color).withOpacity(.35),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                child: Column(children: [
                  Icon(icon, size: 26, color: look.onWash(color)),
                  const SizedBox(height: 3),
                  Text(text, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w700, color: look.onWash(color))),
                ]),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: SectionTitle(app.tr('المواد', 'Matières', 'Subjects'))),
          if (!mine) TextButton(onPressed: () => setState(() => _other = null), child: Text(app.tr('العودة إلى سنتي', 'Mon année', 'Back to my year'))),
        ]),
        const SizedBox(height: 6),
        Pop(
          onTap: () async {
            final r = await pickLevel(context, level: level, stream: stream, title: app.tr('تصفح أي مستوى', 'Parcourir un niveau', 'Browse any level'));
            if (r != null && mounted) setState(() => _other = r);
          },
          color: levelOf(level).cycle.color,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(children: [
            Text(levelOf(level).cycle.emoji, style: const TextStyle(fontSize: 22, height: 1.2)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(levelLabel(level, stream, app.lang), style: const TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
            Text(app.tr('تغيير', 'Changer', 'Change'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
            const Icon(Icons.expand_more_rounded, color: Colors.white),
          ]),
        ),
        const SizedBox(height: 12),
        SubjectGrid(level: level, stream: stream),
        const SizedBox(height: 22),
        SectionTitle(app.tr('الامتحانات الرسمية', 'Examens officiels', 'Official exams')),
        const SizedBox(height: 8),
        for (final l in const ['3AS', '4AM', '5AP']) ...[
          OfficialCard(level: l, stream: l == s.level ? s.stream : ''),
          const SizedBox(height: 10),
        ],
      ]),
      bottomNavigationBar: const AdBanner(),
    );
  }

  Future<void> _refresh(BuildContext context) async {
    final app = App.read(context), before = app.library.files.length;
    final r = await app.library.refresh(manual: true);
    if (!context.mounted) return;
    final added = app.library.files.length - before;
    toast(
      context,
      switch (r) {
        SyncResult.offline => app.tr('لا يوجد اتصال بالإنترنت', 'Pas de connexion', 'No connection'),
        SyncResult.updated when added > 0 => app.tr('أُضيف $added ملفاً جديداً', '$added nouveaux fichiers', '$added new files'),
        _ => app.tr('القائمة محدّثة', 'La liste est à jour', 'The list is up to date'),
      },
    );
  }
}
