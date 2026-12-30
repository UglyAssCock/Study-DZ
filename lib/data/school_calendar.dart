import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import 'curriculum.dart';

class SchoolEvent {
  const SchoolEvent({
    required this.id,
    required this.kind,
    required this.title,
    required this.start,
    required this.end,
    required this.levels,
    required this.confirmed,
    this.term = 0,
  });

  final String id;

  /// 'term_exam', 'bac', 'bem', 'mock', 'holiday', 'start' or 'info'.
  final String kind;
  final L10nText title;
  final DateTime start, end;

  /// Empty means every level.
  final Set<String> levels;

  /// False while the ministry has not announced the date.
  final bool confirmed;
  final int term;

  bool concerns(String level) => levels.isEmpty || levels.contains(level);
}

/// Exam dates. They come from assets/calendar.json, which the app also re-reads online, so a date can
/// be corrected on GitHub without publishing a new version of the app.
class SchoolCalendar extends ChangeNotifier {
  List<SchoolEvent> events = const [];

  bool use(String json) {
    final parsed = parse(json);
    if (parsed == null) return false;
    events = parsed;
    notifyListeners();
    return true;
  }

  static List<SchoolEvent>? parse(String json) {
    try {
      final m = jsonDecode(json);
      if (m is! Map || m['version'] != 2) return null;
      final out = <SchoolEvent>[];
      for (final e in m['events'] as List) {
        final start = parseDay(e['start']);
        if (start == null) continue;
        final t = e['title'] as Map;
        out.add(SchoolEvent(
          id: '${e['id']}',
          kind: '${e['kind']}',
          title: L10nText('${t['ar']}', '${t['fr']}', '${t['en']}'),
          start: start,
          end: parseDay(e['end']) ?? start,
          levels: {for (final l in (e['levels'] as List? ?? const [])) '$l'},
          confirmed: e['confirmed'] == true,
          term: (e['term'] as num?)?.toInt() ?? 0,
        ));
      }
      return out..sort((a, b) => a.start.compareTo(b.start));
    } catch (_) {
      return null;
    }
  }

  /// The national exam at the end of [level], or null when there is none.
  ///
  /// When the file has no future date yet, the usual one is estimated and marked as not confirmed: the
  /// BAC starts on the second Sunday of June and the BEM about a week earlier.
  SchoolEvent? nationalExam(String level, DateTime today) {
    final kind = switch (level) { '3AS' => 'bac', '4AM' => 'bem', _ => null };
    if (kind == null) return null;
    final day = dayOf(today);
    for (final e in events) {
      if (e.kind == kind && !e.end.isBefore(day)) return e;
    }
    final year = day.month >= 7 ? day.year + 1 : day.year;
    final june = DateTime(year, 6, 1);
    final second = addDays(june, (7 - june.weekday % 7) % 7 + 7);
    final start = kind == 'bac' ? second : addDays(second, -6);
    if (start.isBefore(day)) return null;
    return SchoolEvent(
      id: '$kind-$year',
      kind: kind,
      title: kind == 'bac'
          ? const L10nText('بكالوريا', 'Baccalauréat', 'Baccalaureate')
          : const L10nText('شهادة التعليم المتوسط', 'BEM', 'BEM'),
      start: start,
      end: addDays(start, kind == 'bac' ? 4 : 3),
      levels: {level},
      confirmed: false,
    );
  }

  /// Next term exams for [level] (also the ones going on today).
  SchoolEvent? nextTermExam(String level, DateTime today) {
    final day = dayOf(today);
    for (final e in events) {
      if (e.kind == 'term_exam' && e.concerns(level) && !e.end.isBefore(day)) return e;
    }
    return null;
  }

  /// The term being studied on [today].
  int termOf(String level, DateTime today) {
    final next = nextTermExam(level, today);
    if (next != null && next.term > 0 && daysBetween(dayOf(today), next.start) < 130) return next.term;
    return switch (today.month) { >= 9 && <= 12 => 1, 1 || 2 || 3 => 2, _ => 3 };
  }

  /// The term whose marks the student is getting. They come back in the weeks after the exams, so a term
  /// stays for a month after its exams began.
  int marksTermOf(String level, DateTime today) {
    for (final e in events) {
      if (e.kind != 'term_exam' || e.term == 0 || !e.concerns(level)) continue;
      final days = daysBetween(e.start, dayOf(today));
      if (days >= 0 && days <= 30) return e.term;
    }
    return termOf(level, today);
  }

  List<SchoolEvent> inMonth(String level, int year, int month) {
    final first = DateTime(year, month), last = DateTime(year, month + 1, 0);
    return events.where((e) => e.concerns(level) && !e.end.isBefore(first) && !e.start.isAfter(last)).toList();
  }
}
