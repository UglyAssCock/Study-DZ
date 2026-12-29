/// Small date helpers. Days are handled as calendar dates, never as 24-hour blocks, so a change of
/// clock or time zone cannot shift a streak or a countdown.
DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

DateTime addDays(DateTime day, int n) => DateTime(day.year, day.month, day.day + n);

int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String dayKey(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

DateTime? parseDay(Object? s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch('$s');
  return m == null ? null : DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

/// The school week starts on Sunday in Algeria.
DateTime weekStart(DateTime t) => addDays(dayOf(t), -(t.weekday % 7));

const _ar = ['جانفي', 'فيفري', 'مارس', 'أفريل', 'ماي', 'جوان', 'جويلية', 'أوت', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
const _fr = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
const _en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _dAr = ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const _dFr = ['Dimanche', 'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];
const _dEn = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const _sAr = ['أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];

String monthName(int month, String lang) => (lang == 'fr' ? _fr : lang == 'en' ? _en : _ar)[month - 1];

/// [weekday] as in [DateTime.weekday]; Sunday may be 0 or 7.
String weekdayName(int weekday, String lang, {bool short = false}) {
  final i = weekday % 7;
  if (lang == 'ar') return (short ? _sAr : _dAr)[i];
  final s = (lang == 'fr' ? _dFr : _dEn)[i];
  return short ? s.substring(0, 3) : s;
}

String longDate(DateTime d, String lang) => '${d.day} ${monthName(d.month, lang)} ${d.year}';
String shortDate(DateTime d, String lang) => '${d.day} ${monthName(d.month, lang)}';
