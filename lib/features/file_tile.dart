import 'package:flutter/material.dart';

import '../core/app.dart';
import '../data/curriculum.dart';
import '../data/study_file.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'viewer.dart';

IconData iconOf(DocType t) => switch (t) {
      DocType.lesson => Icons.menu_book_rounded,
      DocType.summary => Icons.bolt_rounded,
      DocType.test => Icons.edit_note_rounded,
      DocType.exam => Icons.assignment_rounded,
      DocType.book => Icons.auto_stories_rounded,
      DocType.official => Icons.emoji_events_rounded,
    };

/// "4 صفحات", "صفحة واحدة"...
String pagesLabel(int n, String lang) {
  if (lang != 'ar') return '$n p.';
  if (n == 1) return 'صفحة واحدة';
  if (n == 2) return 'صفحتان';
  final r = n % 100;
  return r >= 3 && r <= 10 ? '$n صفحات' : r >= 11 ? '$n صفحة' : '$n صفحة';
}

/// A document in a list: what it is, where and when it is from, and whether the solution is inside.
class FileTile extends StatelessWidget {
  const FileTile(this.file, {super.key, this.showSubject = false, this.showLevel = false});
  final StudyFile file;
  final bool showSubject, showLevel;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), lang = app.lang, f = file;
    final subject = subjectOf(f.subject), fav = app.progress.isFavourite(f.path);
    final mark = app.progress.markOf(f.path);
    final where = [
      if (showSubject) subjectName(f.subject, lang, f.level),
      if (showLevel) levelOf(f.level).short.of(lang),
      if (f.isOfficial && f.stream != 'ALL') streamName(f.stream, lang),
      // First-year lists only hold the papers of the student's own common core.
      if (f.forStreams.isNotEmpty && f.forStreams.length < 3 && (f.level != '1AS' || showLevel))
        for (final s in f.forStreams) streamName(s, lang),
    ].join(' · ');
    final title = [f.title(lang), if (!f.isOfficial && !f.hasOwnTitle && f.yearLabel.isNotEmpty) f.yearLabel].join(' ');

    return Pop(
      onTap: () => openFile(context, f),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 46,
          height: 54,
          decoration: BoxDecoration(color: subject.color, borderRadius: BorderRadius.circular(13)),
          child: Icon(iconOf(f.type), color: Colors.white, size: 25),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w800, color: look.ink)),
            if (f.school.isNotEmpty)
              Text(f.school,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w500, color: look.soft)),
            if (f.topic.isNotEmpty && !f.hasOwnTitle)
              Text(f.topic,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w700, color: look.onWash(subject.color))),
            if (where.isNotEmpty)
              Text(where, style: TextStyle(fontSize: 13.5, height: 1.4, fontWeight: FontWeight.w500, color: look.soft)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 5, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (f.hasSolution)
                Tag(app.tr('مع الحل', 'Avec corrigé', 'With solution'), color: Brand.green, icon: Icons.check_circle_rounded, solid: true),
              if (f.hasOwnTitle) Tag(f.kind(lang), color: subject.color),
              if (f.hasOwnTitle && f.yearLabel.isNotEmpty) Tag(f.yearLabel, color: look.soft),
              if (f.pages > 0) Tag(pagesLabel(f.pages, lang), color: look.soft),
              if (f.sizeKb > 0) Tag(sizeLabel(f.sizeKb, lang), color: look.soft),
              if (f.school.isEmpty && f.topic.isEmpty && f.number.isNotEmpty)
                Tag(app.tr('رقم ${f.number}', 'N° ${f.number}', 'No. ${f.number}'), color: look.soft),
              if (mark != null && mark.part > 0 && mark.pages > 1)
                Tag('${mark.page}/${mark.pages}', color: Brand.flame, icon: Icons.bookmark_rounded),
              _SavedMark(f),
            ]),
          ]),
        ),
        IconButton(
          tooltip: fav
              ? app.tr('إزالة من المفضلة', 'Retirer des favoris', 'Remove from favourites')
              : app.tr('أضف إلى المفضلة', 'Ajouter aux favoris', 'Add to favourites'),
          onPressed: () => app.progress.toggleFavourite(f.path),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: .7, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: c)),
            child: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(fav), color: fav ? const Color(0xFFE5406B) : look.soft, size: 24),
          ),
        ),
      ]),
    );
  }
}

class _SavedMark extends StatelessWidget {
  const _SavedMark(this.file);
  final StudyFile file;

  @override
  Widget build(BuildContext context) {
    final app = App.read(context);
    return ListenableBuilder(
      listenable: app.downloads,
      builder: (context, _) {
        final active = app.downloads.active(file);
        if (active != null) {
          return ValueListenableBuilder<double?>(
            valueListenable: active.progress,
            builder: (_, v, __) => SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 3, value: v)),
          );
        }
        if (!app.downloads.has(file)) return const SizedBox.shrink();
        return Tag(app.tr('في هاتفك', 'Hors ligne', 'Offline'), color: Brand.greenBright, icon: Icons.offline_pin_rounded);
      },
    );
  }
}

/// Small card for the "recent files" row.
class RecentCard extends StatelessWidget {
  const RecentCard(this.file, {super.key});
  final StudyFile file;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), f = file, c = subjectOf(f.subject).color;
    final part = app.progress.markOf(f.path)?.part ?? 0;
    return SizedBox(
      width: 172,
      child: Pop(
        onTap: () => openFile(context, f),
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(iconOf(f.type), size: 19, color: look.onWash(c)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(subjectName(f.subject, app.lang, f.level),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w700, color: look.onWash(c))),
            ),
          ]),
          const SizedBox(height: 4),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Flexible(
                child: Text([f.title(app.lang), if (!f.isOfficial) f.yearLabel].join(' '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w700)),
              ),
              if (f.about.isNotEmpty)
                Text(f.about, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w500, color: look.soft)),
            ]),
          ),
          const SizedBox(height: 6),
          Bar(part, height: 7, color: c),
        ]),
      ),
    );
  }
}
