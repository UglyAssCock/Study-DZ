import 'curriculum.dart';

/// Coefficients used by the calculator and the study plan.
///
/// They follow the calculators on eddirasa.com/average, read on 29 December 2026. High school keeps its old
/// numbers, because the ministry cancelled the decision of July 2026. Middle school follows the circular
/// no. 470 of 19 September 2026. The third year of primary school has no French and no civics any more
/// (decision no. 16 of 27 July 2026).
///
/// To correct a number, change it here. The BEM and the BAC use the tables of 4AM and 3AS.
const coefficients = <String, Map<String, int>>{
  '1AP': {'arabic': 1, 'math': 1, 'islamic': 1},
  '2AP': {'arabic': 1, 'math': 1, 'islamic': 1},
  '3AP': {'arabic': 1, 'math': 1, 'english': 1, 'science': 1, 'islamic': 1, 'hisgeo': 1},
  '4AP': {'arabic': 1, 'math': 1, 'french': 1, 'english': 1, 'science': 1, 'islamic': 1, 'hisgeo': 1, 'civics': 1},
  '5AP': {'arabic': 1, 'math': 1, 'french': 1, 'english': 1, 'science': 1, 'islamic': 1, 'hisgeo': 1, 'civics': 1},
  '1AM': {'arabic': 2, 'math': 2, 'hisgeo': 2, 'french': 1, 'english': 1, 'physics': 1, 'science': 1, 'islamic': 1, 'civics': 1},
  '2AM': {'arabic': 3, 'math': 3, 'french': 2, 'english': 2, 'hisgeo': 2, 'physics': 2, 'science': 2, 'islamic': 1, 'civics': 1},
  '3AM': {'arabic': 3, 'math': 3, 'french': 2, 'english': 2, 'hisgeo': 2, 'physics': 2, 'science': 2, 'islamic': 1, 'civics': 1},
  '4AM': {'arabic': 5, 'math': 4, 'french': 3, 'english': 3, 'hisgeo': 3, 'physics': 2, 'science': 2, 'islamic': 2, 'civics': 1},
  '1AS|TC_ST': {'math': 5, 'physics': 4, 'science': 4, 'arabic': 3, 'french': 2, 'english': 2, 'hisgeo': 2, 'islamic': 2, 'cs': 2, 'engineering': 2},
  '1AS|TC_L': {'arabic': 5, 'hisgeo': 3, 'french': 3, 'english': 3, 'islamic': 2, 'math': 2, 'science': 2, 'physics': 2, 'cs': 2},
  '2AS|SE': {'science': 6, 'math': 5, 'physics': 5, 'arabic': 2, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|MATH': {'math': 7, 'physics': 6, 'arabic': 2, 'science': 2, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|TM': {'engineering': 6, 'math': 6, 'physics': 5, 'arabic': 2, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|GE': {'accounting': 5, 'economy': 4, 'math': 3, 'hisgeo': 3, 'arabic': 2, 'law': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|LP': {'arabic': 5, 'philo': 5, 'hisgeo': 4, 'french': 3, 'english': 3, 'islamic': 2, 'math': 2, 'science': 2, 'physics': 2},
  '2AS|LE': {'arabic': 4, 'french': 4, 'english': 4, 'third_lang': 4, 'hisgeo': 4, 'islamic': 2, 'math': 2},
  '3AS|SE': {'science': 6, 'math': 5, 'physics': 5, 'arabic': 3, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|MATH': {'math': 7, 'physics': 6, 'arabic': 3, 'science': 2, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|TM': {'engineering': 7, 'math': 6, 'physics': 6, 'arabic': 3, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|GE': {'accounting': 6, 'economy': 5, 'math': 5, 'hisgeo': 4, 'arabic': 3, 'law': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|LP': {'arabic': 6, 'philo': 6, 'hisgeo': 4, 'french': 3, 'english': 3, 'islamic': 2, 'math': 2},
  '3AS|LE': {'arabic': 5, 'french': 5, 'english': 5, 'third_lang': 4, 'hisgeo': 2, 'islamic': 2, 'math': 2, 'philo': 2},
};

/// Subjects that not every student has: the coefficient, and whether the calculator shows the subject
/// before the student has chosen. In middle school a student takes either art or music.
Map<String, (int coefficient, bool usual)> optionalSubjects(String level) => switch (levelOf(level).cycle) {
      Cycle.primary => {
          'sport': (1, true),
          'art': (1, true),
          'music': (1, true),
          if (level == '4AP' || level == '5AP') 'amazigh': (1, false),
        },
      Cycle.middle => {'sport': (1, true), 'art': (1, true), 'music': (1, false), 'cs': (1, false), 'amazigh': (2, false)},
      Cycle.high => {'sport': (1, true), if (level != '3AS') 'art': (1, true), 'amazigh': (2, false)},
    };

String tableKey(String level, String stream) => level.endsWith('AS') ? '$level|$stream' : level;

/// Whether students of [level] and [stream] are taught [subject].
bool hasSubject(String level, String stream, String subject) =>
    (coefficients[tableKey(level, stream)]?.containsKey(subject) ?? false) || optionalSubjects(level).containsKey(subject);
