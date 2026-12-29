/// Coefficients used by the calculator and the study plan.
///
/// To correct one, change the number here. `term` tables are for the marks of a school term, `exam`
/// tables for the BEM and the BAC.
const termCoefficients = <String, Map<String, int>>{
  '1AP': {'arabic': 1, 'math': 1, 'islamic': 1, 'science': 1, 'civics': 1},
  '2AP': {'arabic': 1, 'math': 1, 'islamic': 1, 'science': 1, 'civics': 1},
  '3AP': {'arabic': 1, 'math': 1, 'french': 1, 'english': 1, 'science': 1, 'islamic': 1, 'hisgeo': 1, 'civics': 1},
  '4AP': {'arabic': 1, 'math': 1, 'french': 1, 'english': 1, 'science': 1, 'islamic': 1, 'hisgeo': 1, 'civics': 1},
  '5AP': {'arabic': 1, 'math': 1, 'french': 1, 'english': 1, 'science': 1, 'islamic': 1, 'hisgeo': 1, 'civics': 1},
  '1AM': {'arabic': 2, 'math': 2, 'hisgeo': 2, 'french': 1, 'english': 1, 'physics': 1, 'science': 1, 'islamic': 1, 'civics': 1, 'cs': 1},
  '2AM': {'arabic': 3, 'math': 3, 'french': 2, 'hisgeo': 2, 'physics': 2, 'science': 2, 'english': 1, 'islamic': 1, 'civics': 1, 'cs': 1},
  '3AM': {'arabic': 3, 'math': 3, 'french': 2, 'hisgeo': 2, 'physics': 2, 'science': 2, 'english': 1, 'islamic': 1, 'civics': 1, 'cs': 1},
  '4AM': {'arabic': 5, 'math': 4, 'french': 3, 'hisgeo': 3, 'physics': 2, 'science': 2, 'english': 2, 'islamic': 2, 'civics': 1, 'cs': 1},
  '1AS|TC_ST': {'math': 5, 'physics': 4, 'science': 4, 'arabic': 3, 'french': 2, 'english': 2, 'hisgeo': 2, 'islamic': 2, 'cs': 2, 'engineering': 2},
  '1AS|TC_L': {'arabic': 5, 'hisgeo': 3, 'french': 3, 'english': 3, 'islamic': 2, 'math': 2, 'science': 2, 'physics': 2, 'cs': 2},
  '2AS|SE': {'science': 6, 'math': 5, 'physics': 5, 'arabic': 3, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|MATH': {'math': 7, 'physics': 6, 'arabic': 3, 'science': 2, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|TM': {'engineering': 6, 'math': 6, 'physics': 6, 'arabic': 3, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|GE': {'accounting': 5, 'economy': 5, 'math': 5, 'hisgeo': 4, 'arabic': 3, 'law': 2, 'french': 2, 'english': 2, 'islamic': 2},
  '2AS|LP': {'arabic': 6, 'philo': 5, 'hisgeo': 4, 'french': 3, 'english': 3, 'islamic': 2, 'math': 2},
  '2AS|LE': {'arabic': 5, 'french': 5, 'english': 5, 'third_lang': 4, 'hisgeo': 2, 'islamic': 2, 'math': 2},
  '3AS|SE': {'science': 6, 'math': 5, 'physics': 5, 'arabic': 3, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|MATH': {'math': 7, 'physics': 6, 'arabic': 3, 'science': 2, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|TM': {'engineering': 6, 'math': 6, 'physics': 6, 'arabic': 3, 'hisgeo': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|GE': {'accounting': 6, 'economy': 5, 'math': 5, 'hisgeo': 4, 'arabic': 3, 'law': 2, 'french': 2, 'english': 2, 'islamic': 2, 'philo': 2},
  '3AS|LP': {'arabic': 6, 'philo': 6, 'hisgeo': 4, 'french': 3, 'english': 3, 'islamic': 2, 'math': 2},
  '3AS|LE': {'arabic': 5, 'french': 5, 'english': 5, 'third_lang': 5, 'hisgeo': 2, 'islamic': 2, 'math': 2, 'philo': 2},
};

/// The BAC uses the third-year table. The BEM has no computer science.
const examCoefficients = <String, Map<String, int>>{
  '4AM': {'arabic': 5, 'math': 4, 'french': 3, 'hisgeo': 3, 'physics': 2, 'science': 2, 'english': 2, 'islamic': 2, 'civics': 1},
};

/// Subjects that not every student has. Sport is on by default.
const optionalCoefficients = {'sport': 1, 'amazigh': 2, 'art': 1};

String tableKey(String level, String stream) => level.endsWith('AS') ? '$level|$stream' : level;
