import 'package:flutter/material.dart';

import '../core/app.dart';
import '../data/file_filter.dart';
import '../data/study_file.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Chips for the solution, the year, the type and the files kept on the phone. A chip that would not
/// change anything is not shown.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.files, required this.filter, required this.onChanged, required this.color, this.stream = ''});

  /// The documents before these filters.
  final List<StudyFile> files;

  /// The student's stream, to offer only its papers when others are in the list too.
  final String stream;
  final FileFilter filter;
  final ValueChanged<FileFilter> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), lang = app.lang;
    final types = {for (final f in files) f.type}, years = FileFilter.years(files), solved = files.where((f) => f.hasSolution).length;
    final mocks = files.where((f) => f.isMock).length;
    final named = stream.isEmpty ? 0 : files.where((f) => f.forStreams.isNotEmpty).length;
    final mine = named == 0 ? 0 : files.where((f) => f.forStreams.contains(stream)).length;
    final saved = files.where(app.downloads.has).length, y = filter.year;
    return ChipRow([
      if (!filter.isEmpty)
        PopChip(app.tr('مسح', 'Effacer', 'Clear'), icon: Icons.close_rounded, selected: false, onTap: () => onChanged(FileFilter(term: filter.term))),
      if (solved > 0 || filter.solved)
        PopChip(
          app.tr('مع الحل ($solved)', 'Avec corrigé ($solved)', 'With solution ($solved)'),
          icon: Icons.check_circle_rounded,
          selected: filter.solved,
          color: Brand.green,
          onTap: () => onChanged(filter.copyWith(solved: !filter.solved)),
        ),
      if ((mine > 0 && mine < named) || filter.stream.isNotEmpty)
        PopChip(
          app.tr('شعبتي ($mine)', 'Ma filière ($mine)', 'My stream ($mine)'),
          icon: Icons.school_rounded,
          selected: filter.stream.isNotEmpty,
          color: color,
          onTap: () => onChanged(filter.copyWith(stream: filter.stream.isEmpty ? stream : '')),
        ),
      if (mocks > 0 || filter.mock)
        PopChip(
          app.tr('تجريبي ($mocks)', 'Blancs ($mocks)', 'Mock ($mocks)'),
          icon: Icons.flag_rounded,
          selected: filter.mock,
          color: color,
          onTap: () => onChanged(filter.copyWith(mock: !filter.mock)),
        ),
      if (years.length > 1 || y != null)
        PopChip(
          y == null ? app.tr('السنة', 'Année', 'Year') : _year(files, y),
          icon: Icons.calendar_month_rounded,
          selected: y != null,
          color: color,
          onTap: () => _pickYear(context, years),
        ),
      if (types.length > 1 || filter.types.isNotEmpty)
        for (final t in DocType.values.where((t) => types.contains(t) || filter.types.contains(t)))
          PopChip(
            docTypeName(t, lang),
            selected: filter.types.contains(t),
            color: color,
            onTap: () => onChanged(filter.copyWith(types: filter.types.contains(t) ? {} : {t})),
          ),
      if (saved > 0 || filter.saved)
        PopChip(
          app.tr('في هاتفي ($saved)', 'Hors ligne ($saved)', 'Offline ($saved)'),
          icon: Icons.offline_pin_rounded,
          selected: filter.saved,
          color: color,
          onTap: () => onChanged(filter.copyWith(saved: !filter.saved)),
        ),
    ]);
  }

  static String _year(List<StudyFile> files, int y) => files.any((f) => f.year == y && !f.isOfficial) ? '$y/${y + 1}' : '$y';

  void _pickYear(BuildContext context, Map<int, int> years) {
    final app = App.read(context);
    showSheet<void>(
      context,
      (c) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.tr('السنة الدراسية', 'Année scolaire', 'School year'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            PopChip(app.tr('كل السنوات', 'Toutes', 'All years'), selected: filter.year == null, color: color, onTap: () {
              Navigator.pop(c);
              onChanged(filter.copyWith(year: () => null));
            }),
            for (final e in years.entries)
              PopChip('${_year(files, e.key)} (${e.value})', selected: filter.year == e.key, color: color, onTap: () {
                Navigator.pop(c);
                onChanged(filter.copyWith(year: () => e.key));
              }),
          ]),
          const SizedBox(height: 12),
          Text(
            app.tr('الملفات التي لا تحمل تاريخاً لا تظهر عند اختيار سنة.', 'Les fichiers sans date ne s\'affichent pas quand une année est choisie.', 'Files without a date are hidden when a year is chosen.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: Look.of(c).soft),
          ),
        ]),
      ),
    );
  }
}

/// Two or three large tabs.
class Segments extends StatelessWidget {
  const Segments({super.key, required this.labels, required this.index, required this.onChanged, this.color = Brand.green, this.counts});
  final List<String> labels;

  /// Small figures under the labels.
  final List<int>? counts;
  final int index;
  final ValueChanged<int> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: look.card, borderRadius: BorderRadius.circular(17), border: Border.all(color: look.line, width: 2)),
      child: Row(children: [
        for (final (i, l) in labels.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 170),
                  curve: easeOutStrong,
                  constraints: const BoxConstraints(minHeight: 42),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  decoration: BoxDecoration(color: i == index ? color : color.withOpacity(0), borderRadius: BorderRadius.circular(12)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      l,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14.5, height: 1.2, fontWeight: FontWeight.w700, color: i == index ? Colors.white : look.soft),
                    ),
                    if (counts != null)
                      Text('${counts![i]}', style: TextStyle(fontSize: 12.5, height: 1.25, fontWeight: FontWeight.w500, color: i == index ? Colors.white : look.soft)),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
