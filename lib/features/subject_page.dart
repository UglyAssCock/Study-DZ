import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/curriculum.dart';
import '../data/file_filter.dart';
import '../data/reminders.dart';
import '../data/study_file.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'bulk_download.dart';
import 'file_tile.dart';
import 'filter_bar.dart';
import 'levels.dart';

/// All documents of one subject in one level.
class SubjectPage extends StatefulWidget {
  const SubjectPage({super.key, required this.level, required this.stream, required this.subject});
  final String level, stream, subject;

  @override
  State<SubjectPage> createState() => _SubjectPageState();
}

class _SubjectPageState extends State<SubjectPage> {
  static const _groups = [
    {DocType.lesson, DocType.summary},
    {DocType.test, DocType.exam},
    {DocType.book},
  ];

  int? _group;
  FileFilter _filter = const FileFilter();
  bool _searching = false;
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _set(FileFilter f) {
    setState(() => _filter = f);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _openGroup(int g) => setState(() {
        _group = g;
        _filter = const FileFilter();
        _text.clear();
        _searching = false;
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), lang = app.lang, s = subjectOf(widget.subject);
    final all = app.library.ofSubject(widget.level, widget.stream, widget.subject);
    final byGroup = [for (final g in _groups) all.where((f) => g.contains(f.type)).toList()];
    // Tests and exams are what most students come for; open them first unless there are none.
    final group = _group ?? (byGroup[1].isNotEmpty ? 1 : byGroup[0].isNotEmpty ? 0 : 2);
    final files = byGroup[group];
    final inTerm = _filter.term == 0 ? files : files.where((f) => f.term == _filter.term).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: s.color,
        foregroundColor: Colors.white,
        systemOverlayStyle: overlay(true),
        titleSpacing: 0,
        centerTitle: false,
        title: _searching
            ? TextField(
                controller: _text,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (t) => _set(_filter.copyWith(text: t)),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white.withOpacity(.18),
                  hintText: app.tr('المدرسة أو الموضوع', 'École ou thème', 'School or topic'),
                  hintStyle: TextStyle(color: Colors.white.withOpacity(.85), fontWeight: FontWeight.w500),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                ),
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.emoji} ${subjectName(s.id, lang, widget.level)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white)),
                Text(levelLabel(widget.level, widget.stream, lang),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: Colors.white)),
              ]),
        actions: [
          IconButton(
            tooltip: _searching ? app.tr('إغلاق البحث', 'Fermer', 'Close search') : app.tr('بحث في هذه المادة', 'Chercher', 'Search'),
            onPressed: () {
              setState(() => _searching = !_searching);
              if (!_searching) {
                _text.clear();
                _set(_filter.copyWith(text: ''));
              }
            },
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Segments(
            labels: [
              '${app.tr('الدروس والملخصات', 'Cours et résumés', 'Lessons')} (${byGroup[0].length})',
              '${app.tr('الفروض والاختبارات', 'Devoirs et compos', 'Tests & exams')} (${byGroup[1].length})',
              '${app.tr('الكتب', 'Manuels', 'Books')} (${byGroup[2].length})',
            ],
            index: group,
            color: s.color,
            onChanged: _openGroup,
          ),
        ),
        if (group != 2 && files.isNotEmpty) ...[
          const SizedBox(height: 10),
          ChipRow([
            for (var t = 0; t <= 3; t++)
              if (t == 0 || files.any((f) => f.term == t))
                PopChip(
                  switch (t) {
                    0 => app.tr('كل الفصول', 'Tous', 'All terms'),
                    1 => app.tr('الفصل الأول', '1er trimestre', 'Term 1'),
                    2 => app.tr('الفصل الثاني', '2e trimestre', 'Term 2'),
                    _ => app.tr('الفصل الثالث', '3e trimestre', 'Term 3'),
                  },
                  selected: _filter.term == t,
                  color: s.color,
                  onTap: () => _set(_filter.copyWith(term: t)),
                ),
          ]),
        ],
        Expanded(
          // Only this part follows the downloads.
          child: ListenableBuilder(
            listenable: app.downloads,
            builder: (context, _) {
              final shown = _filter.apply(files, isSaved: app.downloads.has);
              return CustomScrollView(controller: _scroll, slivers: [
                if (files.length > 1) SliverPadding(padding: const EdgeInsets.only(top: 8), sliver: SliverToBoxAdapter(child: FilterBar(files: inTerm, filter: _filter, onChanged: _set, color: s.color))),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(18, 4, 8, 0),
                    child: Row(children: [
                      Expanded(
                        child: Text(shown.isEmpty ? '' : countFiles(shown.length, lang), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: look.soft)),
                      ),
                      if (shown.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => downloadAll(context, shown, title: '${subjectName(s.id, lang, widget.level)} · ${levelLabel(widget.level, widget.stream, lang)}'),
                          icon: const Icon(Icons.download_for_offline_rounded, size: 20),
                          label: Text(app.tr('تحميل الكل', 'Tout télécharger', 'Download all')),
                        )
                      else
                        const SizedBox(height: 48),
                    ]),
                  ),
                ),
                if (shown.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: files.isEmpty
                            ? FennecSays(app.tr('لا توجد ملفات هنا بعد.', 'Pas encore de fichiers ici.', 'No files here yet.'), mood: Mood.worried)
                            : FennecSays(
                                app.tr('لا يوجد ملف بهذه الشروط.', 'Aucun fichier avec ces filtres.', 'No file matches these filters.'),
                                mood: Mood.worried,
                                action: app.tr('مسح الفلاتر', 'Effacer les filtres', 'Clear the filters'),
                                onAction: () {
                                  _text.clear();
                                  _set(const FileFilter());
                                },
                              ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    sliver: SliverList.separated(
                      itemCount: shown.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 9),
                      itemBuilder: (_, i) => FileTile(shown[i], key: ValueKey(shown[i].path)),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]),
      bottomNavigationBar: const AdBanner(),
    );
  }
}
