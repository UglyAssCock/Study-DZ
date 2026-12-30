import 'package:flutter/material.dart';

/// A text in the app's three languages.
class L10nText {
  const L10nText(this.ar, this.fr, this.en);
  final String ar, fr, en;
  String of(String lang) => lang == 'fr' ? fr : lang == 'en' ? en : ar;
}

enum Cycle {
  primary('primaire', L10nText('التعليم الابتدائي', 'Primaire', 'Primary school'), '🎒', Color(0xFFCC430E)),
  middle('moyen', L10nText('التعليم المتوسط', 'Moyen (CEM)', 'Middle school'), '📐', Color(0xFF2F62D9)),
  high('secondaire', L10nText('التعليم الثانوي', 'Secondaire (Lycée)', 'High school'), '🎓', Color(0xFF7A3FD1));

  const Cycle(this.code, this.name3, this.emoji, this.color);
  final String code;
  final L10nText name3;
  final String emoji;
  final Color color;
}

class Level {
  const Level(this.code, this.cycle, this.name, this.short);
  final String code;
  final Cycle cycle;
  final L10nText name, short;

  bool get hasStreams => cycle == Cycle.high;
}

const levels = <Level>[
  Level('1AP', Cycle.primary, L10nText('السنة الأولى ابتدائي', '1ère année primaire', '1st year primary'), L10nText('1 ابتدائي', '1AP', '1AP')),
  Level('2AP', Cycle.primary, L10nText('السنة الثانية ابتدائي', '2ème année primaire', '2nd year primary'), L10nText('2 ابتدائي', '2AP', '2AP')),
  Level('3AP', Cycle.primary, L10nText('السنة الثالثة ابتدائي', '3ème année primaire', '3rd year primary'), L10nText('3 ابتدائي', '3AP', '3AP')),
  Level('4AP', Cycle.primary, L10nText('السنة الرابعة ابتدائي', '4ème année primaire', '4th year primary'), L10nText('4 ابتدائي', '4AP', '4AP')),
  Level('5AP', Cycle.primary, L10nText('السنة الخامسة ابتدائي', '5ème année primaire', '5th year primary'), L10nText('5 ابتدائي', '5AP', '5AP')),
  Level('1AM', Cycle.middle, L10nText('السنة الأولى متوسط', '1ère année moyenne', '1st year middle school'), L10nText('1 متوسط', '1AM', '1AM')),
  Level('2AM', Cycle.middle, L10nText('السنة الثانية متوسط', '2ème année moyenne', '2nd year middle school'), L10nText('2 متوسط', '2AM', '2AM')),
  Level('3AM', Cycle.middle, L10nText('السنة الثالثة متوسط', '3ème année moyenne', '3rd year middle school'), L10nText('3 متوسط', '3AM', '3AM')),
  Level('4AM', Cycle.middle, L10nText('السنة الرابعة متوسط (BEM)', '4ème année moyenne (BEM)', '4th year middle school (BEM)'), L10nText('4 متوسط', '4AM', '4AM')),
  Level('1AS', Cycle.high, L10nText('السنة الأولى ثانوي', '1ère année secondaire', '1st year high school'), L10nText('1 ثانوي', '1AS', '1AS')),
  Level('2AS', Cycle.high, L10nText('السنة الثانية ثانوي', '2ème année secondaire', '2nd year high school'), L10nText('2 ثانوي', '2AS', '2AS')),
  Level('3AS', Cycle.high, L10nText('السنة الثالثة ثانوي (BAC)', '3ème année secondaire (BAC)', '3rd year high school (BAC)'), L10nText('3 ثانوي', '3AS', '3AS')),
];

final _levelByCode = {for (final l in levels) l.code: l};
Level levelOf(String code) => _levelByCode[code] ?? levels.last;

class StudyStream {
  const StudyStream(this.code, this.name, this.emoji);
  final String code;
  final L10nText name;
  final String emoji;
}

const commonCores = <StudyStream>[
  StudyStream('TC_ST', L10nText('جذع مشترك علوم وتكنولوجيا', 'Tronc commun sciences et technologie', 'Common core, science & technology'), '🔬'),
  StudyStream('TC_L', L10nText('جذع مشترك آداب', 'Tronc commun lettres', 'Common core, humanities'), '✒️'),
];

const bacStreams = <StudyStream>[
  StudyStream('SE', L10nText('علوم تجريبية', 'Sciences expérimentales', 'Experimental sciences'), '🧬'),
  StudyStream('MATH', L10nText('رياضيات', 'Mathématiques', 'Mathematics'), '♾️'),
  StudyStream('TM', L10nText('تقني رياضي', 'Technique mathématique', 'Technical mathematics'), '⚙️'),
  StudyStream('GE', L10nText('تسيير واقتصاد', 'Gestion et économie', 'Management & economics'), '📊'),
  StudyStream('LP', L10nText('آداب وفلسفة', 'Lettres et philosophie', 'Literature & philosophy'), '📜'),
  StudyStream('LE', L10nText('لغات أجنبية', 'Langues étrangères', 'Foreign languages'), '🌐'),
];

/// Streams a student of [level] can choose; empty below high school.
List<StudyStream> streamsOf(String level) => switch (level) {
      '1AS' => commonCores,
      '2AS' || '3AS' => bacStreams,
      _ => const [],
    };

/// [stream] when it exists in [level], otherwise the first one ('' below high school).
String validStream(String level, String? stream) {
  final all = streamsOf(level);
  if (all.isEmpty) return '';
  return all.any((s) => s.code == stream) ? stream! : all.first.code;
}

String streamName(String code, String lang) {
  for (final s in [...commonCores, ...bacStreams]) {
    if (s.code == code) return s.name.of(lang);
  }
  return '';
}

class Subject {
  const Subject(this.id, this.name, this.emoji, this.color);
  final String id;
  final L10nText name;
  final String emoji;

  /// Dark enough for white text on top (checked by a test).
  final Color color;
}

const _subjects = <Subject>[
  Subject('arabic', L10nText('اللغة العربية', 'Arabe', 'Arabic'), '📖', Color(0xFF0B7F73)),
  Subject('math', L10nText('الرياضيات', 'Mathématiques', 'Mathematics'), '📐', Color(0xFF2C5FE0)),
  Subject('physics', L10nText('العلوم الفيزيائية', 'Physique', 'Physics'), '⚛️', Color(0xFF7440D6)),
  Subject('science', L10nText('علوم الطبيعة والحياة', 'Sciences naturelles', 'Life sciences'), '🌱', Color(0xFF1B8046)),
  Subject('islamic', L10nText('العلوم الإسلامية', 'Sciences islamiques', 'Islamic studies'), '🕌', Color(0xFF09708A)),
  Subject('hisgeo', L10nText('التاريخ والجغرافيا', 'Histoire-géographie', 'History & geography'), '🌍', Color(0xFFB4520F)),
  Subject('civics', L10nText('التربية المدنية', 'Éducation civique', 'Civics'), '⚖️', Color(0xFF4E5BC4)),
  Subject('french', L10nText('اللغة الفرنسية', 'Français', 'French'), '🗼', Color(0xFFC92A6B)),
  Subject('english', L10nText('اللغة الإنجليزية', 'Anglais', 'English'), '💬', Color(0xFFCB3737)),
  Subject('cs', L10nText('المعلوماتية', 'Informatique', 'Computer science'), '💻', Color(0xFF0A74A8)),
  Subject('philo', L10nText('الفلسفة', 'Philosophie', 'Philosophy'), '🦉', Color(0xFF8A3E97)),
  Subject('accounting', L10nText('التسيير المحاسبي والمالي', 'Comptabilité et finance', 'Accounting & finance'), '🧾', Color(0xFF2D7A33)),
  Subject('economy', L10nText('الاقتصاد والمناجمنت', 'Économie et management', 'Economics & management'), '📈', Color(0xFF946200)),
  Subject('law', L10nText('القانون', 'Droit', 'Law'), '🏛️', Color(0xFF7A5230)),
  Subject('engineering', L10nText('التكنولوجيا', 'Technologie', 'Technology'), '⚙️', Color(0xFF4A6178)),
  Subject('third_lang', L10nText('اللغة الأجنبية الثالثة', '3ème langue étrangère', 'Third foreign language'), '🗣️', Color(0xFFBF4A0A)),
  Subject('amazigh', L10nText('اللغة الأمازيغية', 'Tamazight', 'Tamazight'), 'ⵣ', Color(0xFF1470B8)),
  Subject('art', L10nText('التربية الفنية', 'Éducation artistique', 'Art & music'), '🎨', Color(0xFFBE3F86)),
  Subject('music', L10nText('التربية الموسيقية', 'Éducation musicale', 'Music'), '🎵', Color(0xFF8E44AD)),
  Subject('sport', L10nText('التربية البدنية', 'Éducation physique', 'Physical education'), '🏃', Color(0xFFB0530A)),
  // Only in the high school calculator: marks that add points without a coefficient.
  Subject('projects', L10nText('المشاريع', 'Projets', 'Projects'), '🧩', Color(0xFF0A74A8)),
  Subject('reading', L10nText('المطالعة', 'Lecture', 'Reading'), '📚', Color(0xFF1B8046)),
];

final _subjectById = {for (final s in _subjects) s.id: s};
Subject subjectOf(String id) =>
    _subjectById[id] ?? Subject(id, L10nText(id, id, id), '📘', const Color(0xFF147A42));
Iterable<Subject> get allSubjects => _subjects;

/// Some subjects have another official name in primary and middle school.
String subjectName(String id, String lang, [String? level]) {
  final cycle = level == null ? null : levelOf(level).cycle;
  if (id == 'islamic' && cycle != null && cycle != Cycle.high) {
    return const L10nText('التربية الإسلامية', 'Éducation islamique', 'Islamic education').of(lang);
  }
  if (id == 'science' && cycle == Cycle.primary) {
    return const L10nText('التربية العلمية', 'Éducation scientifique', 'Science').of(lang);
  }
  return subjectOf(id).name.of(lang);
}
