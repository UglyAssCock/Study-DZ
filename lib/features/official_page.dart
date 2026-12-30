import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/curriculum.dart';
import '../data/file_filter.dart';
import '../data/plan.dart';
import '../data/reminders.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'bulk_download.dart';
import 'file_tile.dart';
import 'filter_bar.dart';

/// Official papers since 2008: exam, stream, subject, then year.
class OfficialPage extends StatefulWidget {
  const OfficialPage({super.key, required this.level, this.stream = ''});
  final String level, stream;

  @override
  State<OfficialPage> createState() => _OfficialPageState();
}

class _OfficialPageState extends State<OfficialPage> {
  static const _exams = ['3AS', '4AM', '5AP'];

  /// The exam of the student's cycle: the BAC for the first and second year of high school too.
  late String _level = _exams.contains(widget.level) ? widget.level : _exams[2 - levelOf(widget.level).cycle.index];
  late String _stream = _level == widget.level ? widget.stream : '';
  String _subject = '';
  FileFilter _filter = const FileFilter();

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), lang = app.lang;
    if (_level == '3AS' && _stream.isEmpty) _stream = 'SE';
    final all = app.library.official(_level, stream: _stream), weights = planWeights(_level, _stream, const {});
    final subjects = {for (final f in all) f.subject}.toList()..sort((a, b) => (weights[b] ?? 0).compareTo(weights[a] ?? 0));
    if (!subjects.contains(_subject)) _subject = '';
    final files = _subject.isEmpty ? all : all.where((f) => f.subject == _subject).toList();
    final color = _subject.isEmpty ? Brand.green : subjectOf(_subject).color;
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('الامتحانات الرسمية', 'Examens officiels', 'Official exams'))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
          child: Segments(
            labels: [app.tr('البكالوريا', 'BAC', 'BAC'), app.tr('شهادة المتوسط', 'BEM', 'BEM'), app.tr('شهادة الابتدائي', '5ème', 'Primary')],
            index: _exams.indexOf(_level),
            onChanged: (i) => setState(() {
              _level = _exams[i];
              _stream = _level == widget.level ? widget.stream : '';
              _filter = const FileFilter();
            }),
          ),
        ),
        if (_level == '3AS') ...[
          const SizedBox(height: 10),
          ChipRow([
            for (final s in bacStreams)
              PopChip(s.name.of(lang), emoji: s.emoji, selected: s.code == _stream, color: Cycle.high.color, onTap: () => setState(() => _stream = s.code)),
          ]),
        ],
        const SizedBox(height: 8),
        ChipRow([
          PopChip(app.tr('كل المواد', 'Toutes', 'All subjects'), selected: _subject.isEmpty, onTap: () => setState(() => _subject = '')),
          for (final s in subjects)
            PopChip(subjectName(s, lang, _level), emoji: subjectOf(s).emoji, selected: s == _subject, color: subjectOf(s).color, onTap: () => setState(() => _subject = s)),
        ]),
        Expanded(
          child: ListenableBuilder(
            listenable: app.downloads,
            builder: (context, _) {
              final shown = _filter.apply(files, isSaved: app.downloads.has);
              return ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 20),
                itemCount: shown.isEmpty ? 2 : shown.length + 1,
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      FilterBar(files: files, filter: _filter, onChanged: (f) => setState(() => _filter = f), color: color),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(18, 2, 8, 0),
                        child: Row(children: [
                          Expanded(child: Text(shown.isEmpty ? '' : countFiles(shown.length, lang), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: look.soft))),
                          if (shown.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => downloadAll(context, shown, title: app.tr('الامتحانات الرسمية', 'Examens officiels', 'Official exams')),
                              icon: const Icon(Icons.download_for_offline_rounded, size: 20),
                              label: Text(app.tr('تحميل الكل', 'Tout télécharger', 'Download all')),
                            ),
                        ]),
                      ),
                    ]);
                  }
                  if (shown.isEmpty) {
                    return Padding(padding: const EdgeInsets.all(30), child: FennecSays(app.tr('لا توجد مواضيع هنا.', 'Aucun sujet ici.', 'No papers here.'), mood: Mood.worried));
                  }
                  final f = shown[i - 1], newYear = i == 1 || shown[i - 2].year != f.year;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 9),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // Small, because the year is in the title of every paper.
                      if (_subject.isEmpty && newYear)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 7),
                          child: Row(children: [
                            Text('${f.year}', style: TextStyle(fontSize: 14.5, height: 1.2, fontWeight: FontWeight.w700, color: look.soft)),
                            const SizedBox(width: 10),
                            Expanded(child: Divider(height: 1, thickness: 2, color: look.line)),
                          ]),
                        ),
                      FileTile(f, key: ValueKey(f.path), showSubject: true),
                    ]),
                  );
                },
              );
            },
          ),
        ),
      ]),
      bottomNavigationBar: const AdBanner(),
    );
  }
}
