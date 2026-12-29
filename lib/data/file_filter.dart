import 'search.dart';
import 'study_file.dart';

/// The filters of a list of documents.
class FileFilter {
  const FileFilter({this.types = const {}, this.term = 0, this.year, this.solved = false, this.mock = false, this.saved = false, this.stream = '', this.text = ''});

  /// Empty means every type.
  final Set<DocType> types;

  /// 0 means every term.
  final int term;
  final int? year;
  final bool solved, mock, saved;

  /// Only papers written for this stream.
  final String stream;

  /// Looked for in the school and the topic.
  final String text;

  bool get isEmpty => types.isEmpty && term == 0 && year == null && !solved && !mock && !saved && stream.isEmpty && text.trim().isEmpty;

  FileFilter copyWith({Set<DocType>? types, int? term, int? Function()? year, bool? solved, bool? mock, bool? saved, String? stream, String? text}) => FileFilter(
        types: types ?? this.types,
        term: term ?? this.term,
        year: year == null ? this.year : year(),
        solved: solved ?? this.solved,
        mock: mock ?? this.mock,
        saved: saved ?? this.saved,
        stream: stream ?? this.stream,
        text: text ?? this.text,
      );

  List<StudyFile> apply(List<StudyFile> files, {required bool Function(StudyFile) isSaved}) {
    final q = text.trim().isEmpty ? null : SearchQuery(text);
    return [
      for (final f in files)
        if ((types.isEmpty || types.contains(f.type)) &&
            (term == 0 || f.term == term) &&
            (year == null || f.year == year) &&
            (!solved || f.hasSolution) &&
            (!mock || f.isMock) &&
            (stream.isEmpty || f.forStreams.contains(stream)) &&
            (!saved || isSaved(f)) &&
            (q == null || q.isEmpty || q.matches(f)))
          f,
    ];
  }

  /// Years found in [files], newest first, with the number of documents of each.
  static Map<int, int> years(List<StudyFile> files) {
    final m = <int, int>{};
    for (final f in files) {
      if (f.year != null) m[f.year!] = (m[f.year!] ?? 0) + 1;
    }
    return {for (final y in m.keys.toList()..sort((a, b) => b.compareTo(a))) y: m[y]!};
  }
}
