import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/curriculum.dart';
import '../data/grades.dart';
import '../ui/fennec.dart';
import '../ui/symbol.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'levels.dart';

const _violet = Color(0xFF7440D6);

/// "14.25", "14.5" or "14".
String mark(double v) {
  final s = v.toStringAsFixed(2);
  return s.endsWith('00') ? s.substring(0, s.length - 3) : s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

/// Colour of an average, always readable with white text.
Color gradeColor(double value, int max) {
  final v = value * 20 / max;
  return v < 10
      ? const Color(0xFFC6362F)
      : v < 12
          ? const Color(0xFFB4520F)
          : v < 14
              ? const Color(0xFF2C5FE0)
              : v < 16
                  ? Brand.green
                  : _violet;
}

String mention(App app, double value, int max) {
  final v = value * 20 / max;
  if (v >= 18) return app.tr('ممتاز 🌟', 'Excellent 🌟', 'Excellent 🌟');
  if (v >= 16) return app.tr('جيد جداً 🌟', 'Très bien 🌟', 'Very good 🌟');
  if (v >= 14) return app.tr('جيد 👏', 'Bien 👏', 'Good 👏');
  if (v >= 12) return app.tr('قريب من الجيد', 'Assez bien', 'Fairly good');
  if (v >= 10) return app.tr('مقبول ✅', 'Passable ✅', 'Pass ✅');
  return app.tr('دون المعدل، يمكنك التحسن 💪', 'Sous la moyenne, tu peux progresser 💪', 'Below average, you can improve 💪');
}

/// Average calculator. Marks are saved as they are typed, and every sheet starts empty.
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  (String, String)? _other;
  int? _tab;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), s = app.settings;
    final (level, stream) = _other ?? (s.level, s.stream);
    final exam = officialExam(level);
    final sheets = [Sheet.term1, Sheet.term2, Sheet.term3, if (exam != null) Sheet.exam];
    final tab = (_tab ?? app.calendar.termOf(level, app.now()) - 1).clamp(0, sheets.length);
    final year = tab == sheets.length;
    return ListenableBuilder(
      listenable: app.grades,
      builder: (context, _) => GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          appBar: AppBar(
            title: Text(app.tr('حاسبة المعدل', 'Ma moyenne', 'My average')),
            actions: [
              if (!year && app.grades.hasMarks(level, stream, sheets[tab]))
                IconButton(
                  tooltip: app.tr('مسح العلامات', 'Effacer les notes', 'Clear the marks'),
                  onPressed: () => _clear(app, level, stream, sheets[tab]),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              IconButton(
                tooltip: app.tr('المواد الاختيارية', 'Matières facultatives', 'Optional subjects'),
                onPressed: () => _options(app, level, stream),
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Pop(
                onTap: () async {
                  final r = await pickLevel(context, level: level, stream: stream, title: app.tr('احسب معدل أي مستوى', 'Calculer pour un niveau', 'Calculate for any level'));
                  if (r != null && mounted) {
                    setState(() {
                      _other = r == (s.level, s.stream) ? null : r;
                      _tab = null;
                    });
                  }
                },
                color: _violet,
                radius: 15,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Row(children: [
                  const Icon(Icons.school_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(levelLabel(level, stream, app.lang), style: const TextStyle(fontSize: 15.5, height: 1.35, fontWeight: FontWeight.w800, color: Colors.white))),
                  const Icon(Icons.expand_more_rounded, color: Colors.white),
                ]),
              ),
            ),
            ChipRow([
              for (final (i, sheet) in sheets.indexed)
                PopChip(_sheetName(app, level, sheet), selected: i == tab, color: _violet, onTap: () => _open(i)),
              PopChip(app.tr('السنة والهدف', 'Année et objectif', 'Year & goal'), icon: Icons.flag_rounded, selected: year, color: _violet, onTap: () => _open(sheets.length)),
            ]),
            const SizedBox(height: 4),
            Expanded(
              child: year
                  ? _YearSheet(key: ValueKey('$level|$stream'), level: level, stream: stream)
                  : _MarksSheet(key: ValueKey('$level|$stream|$tab'), level: level, stream: stream, sheet: sheets[tab]),
            ),
          ]),
          bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0 ? null : const AdBanner(),
        ),
      ),
    );
  }

  void _open(int i) {
    FocusScope.of(context).unfocus();
    setState(() => _tab = i);
  }

  Future<void> _clear(App app, String level, String stream, Sheet sheet) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.tr('مسح علامات ${_sheetName(app, level, sheet)}؟', 'Effacer : ${_sheetName(app, level, sheet)} ?', 'Clear ${_sheetName(app, level, sheet)}?')),
        content: Text(app.tr('لا يمكن استرجاعها بعد المسح.', 'Cette action est définitive.', 'This cannot be undone.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.tr('إلغاء', 'Annuler', 'Cancel'))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Brand.red), onPressed: () => Navigator.pop(c, true), child: Text(app.tr('مسح', 'Effacer', 'Clear'))),
        ],
      ),
    );
    if (ok == true) app.grades.clear(level, stream, sheet);
  }

  void _options(App app, String level, String stream) => showSheet<void>(
        context,
        (c) => ListenableBuilder(
          listenable: app.grades,
          builder: (c, _) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(app.tr('هل تدرس هذه المواد؟', 'Étudies-tu ces matières ?', 'Do you take these subjects?'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(app.tr('المواد التي تلغيها لا تدخل في حساب المعدل.', 'Une matière désactivée ne compte pas.', 'A subject you turn off does not count.'),
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, height: 1.45, color: Look.of(c).soft)),
              const SizedBox(height: 12),
              for (final id in Grades.availableOptions(level))
                SwitchListTile(
                  value: app.grades.options(level, stream).contains(id),
                  onChanged: (v) => app.grades.setOption(level, stream, id, v),
                  secondary: Symbol(subjectOf(id).emoji, size: 24, color: Look.of(c).ink),
                  title: Text(subjectName(id, app.lang), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
        ),
      );
}

String _sheetName(App app, String level, Sheet s) => switch (s) {
      Sheet.term1 => app.tr('الفصل الأول', '1er trimestre', 'Term 1'),
      Sheet.term2 => app.tr('الفصل الثاني', '2e trimestre', 'Term 2'),
      Sheet.term3 => app.tr('الفصل الثالث', '3e trimestre', 'Term 3'),
      Sheet.exam => level == '3AS' ? app.tr('البكالوريا', 'BAC', 'BAC') : app.tr('شهادة المتوسط', 'BEM', 'BEM'),
    };

class _MarksSheet extends StatelessWidget {
  const _MarksSheet({super.key, required this.level, required this.stream, required this.sheet});
  final String level, stream;
  final Sheet sheet;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), g = app.grades, max = maxMark(level), single = singleMark(level, sheet);
    final rows = g.rows(level, stream, sheet), r = g.result(level, stream, sheet), goal = g.goal(level, stream);
    final need = r.filled == 0 || r.complete ? null : neededInRest(goal, r, rows, (x) => g.average(level, stream, sheet, x.subject) != null);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _ResultCard(result: r, max: max),
        if (need != null) ...[
          const SizedBox(height: 8),
          Text(
            need > max
                ? app.tr('بلوغ ${mark(goal)} غير ممكن بالعلامات المتبقية.', 'Atteindre ${mark(goal)} n\'est plus possible avec les notes restantes.', 'Reaching ${mark(goal)} is not possible with the remaining marks.')
                : need <= 0
                    ? app.tr('هدفك ${mark(goal)} مضمون مهما كانت العلامات المتبقية.', 'Ton objectif de ${mark(goal)} est déjà assuré.', 'Your goal of ${mark(goal)} is already safe.')
                    : app.tr('لتبلغ ${mark(goal)} تحتاج معدل ${mark(_up(need))} في المواد المتبقية.', 'Pour ${mark(goal)}, il te faut ${mark(_up(need))} de moyenne dans le reste.', 'To reach ${mark(goal)} you need ${mark(_up(need))} on average in the rest.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, height: 1.45, fontWeight: FontWeight.w700, color: look.soft),
          ),
        ],
        if (r.filled >= 2) ...[
          const SizedBox(height: 10),
          PopButton(app.tr('أين أربح نقاطاً أكثر؟', 'Où gagner des points ?', 'Where can I gain points?'),
              icon: Icons.insights_rounded, color: Brand.gold, small: true, onTap: () => _report(context, app)),
        ],
        const SizedBox(height: 14),
        for (final row in rows) ...[
          _SubjectMarks(level: level, stream: stream, sheet: sheet, row: row, max: max, single: single),
          const SizedBox(height: 10),
        ],
        Text(
          single
              ? app.tr('المعدل = مجموع (العلامة × المعامل) ÷ مجموع المعاملات', 'Moyenne = somme (note × coef.) ÷ somme des coef.', 'Average = sum (mark × coefficient) ÷ sum of coefficients')
              : app.tr('معدل المادة = ((التقويم + الفرض) ÷ 2 + الاختبار × 2) ÷ 3', 'Moyenne matière = ((éval. + devoir) ÷ 2 + composition × 2) ÷ 3', 'Subject average = ((class + test) ÷ 2 + exam × 2) ÷ 3'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, height: 1.5, fontWeight: FontWeight.w500, color: look.soft),
        ),
      ],
    );
  }

  Future<void> _report(BuildContext context, App app) async {
    final ok = await offerForAd(
      context,
      title: app.tr('كشف النقاط وأفضل المواد للتحسين', 'Relevé détaillé et priorités', 'Detailed report and priorities'),
      body: app.tr('جدول نقاطك، والمواد التي ترفع معدلك أكثر من غيرها. شاهد إعلاناً قصيراً لدعم التطبيق.', 'Tes points par matière et celles qui font le plus monter ta moyenne. Une courte publicité soutient l\'application.', 'Your points per subject and the ones that raise your average most. A short ad supports the app.'),
      button: app.tr('شاهد الإعلان', 'Voir la publicité', 'Watch the ad'),
    );
    if (!ok || !context.mounted) return;
    await showSheet<void>(context, (_) => _Report(level: level, stream: stream, sheet: sheet));
  }
}

/// Rounded up, so the promise "you need X" is never too low.
double _up(double v) => (v * 100 - 1e-6).ceil() / 100;

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.max});
  final GradeResult result;
  final int max;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), a = result.average;
    if (a == null) {
      return Pop(
        child: Row(children: [
          const Fennec(size: 66),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              app.tr('أدخل علامة الاختبار في أي مادة ليظهر معدلك. تُحفظ علاماتك تلقائياً.', 'Saisis une note de composition pour voir ta moyenne. Tout est enregistré automatiquement.', 'Type an exam mark in any subject to see your average. Everything is saved automatically.'),
              style: const TextStyle(fontSize: 15.5, height: 1.5, fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      );
    }
    final color = gradeColor(a, max), on20 = a * 20 / max;
    return Pop(
      color: color,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              result.complete ? app.tr('معدلك', 'Ta moyenne', 'Your average') : app.tr('معدل مؤقت: ${result.filled} من ${result.total} ${result.total > 10 ? 'مادة' : 'مواد'}', 'Provisoire : ${result.filled} sur ${result.total} matières', 'So far: ${result.filled} of ${result.total} subjects'),
              style: const TextStyle(fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: a),
                    duration: calm(context) ? Duration.zero : const Duration(milliseconds: 260),
                    curve: easeOutStrong,
                    builder: (_, v, __) => Text(v.toStringAsFixed(2), style: const TextStyle(fontSize: 46, height: 1.12, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                  const SizedBox(width: 5),
                  Text('/ $max', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                ],
              ),
            ),
            Text(mention(app, a, max), style: const TextStyle(fontSize: 16.5, height: 1.35, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 3),
            Text(
              app.tr('النقاط ${mark(result.points)} · المعاملات ${result.coefficients}', 'Points ${mark(result.points)} · Coef. ${result.coefficients}', 'Points ${mark(result.points)} · Coefficients ${result.coefficients}'),
              style: const TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w500, color: Colors.white),
            ),
          ]),
        ),
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(shape: BoxShape.circle, color: look.dark ? Colors.white.withOpacity(.16) : Colors.white.withOpacity(.26)),
          child: Center(child: Fennec(size: 68, mood: on20 >= 12 ? Mood.cheer : on20 >= 10 ? Mood.happy : Mood.worried, cap: on20 >= 14)),
        ),
      ]),
    );
  }
}

class _SubjectMarks extends StatelessWidget {
  const _SubjectMarks({required this.level, required this.stream, required this.sheet, required this.row, required this.max, required this.single});
  final String level, stream;
  final Sheet sheet;
  final GradeRow row;
  final int max;
  final bool single;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), g = app.grades, s = subjectOf(row.subject);
    final marks = g.marks(level, stream, sheet, s.id), a = g.average(level, stream, sheet, s.id);
    Widget field(MarkPart part, String label) => Expanded(
          child: MarkField(
            key: ValueKey('${s.id}${part.name}'),
            label: label,
            value: marks[part.index],
            max: max,
            onChanged: (v) => g.setMark(level, stream, sheet, s.id, part, v),
          ),
        );
    final head = Row(children: [
      Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: s.color, borderRadius: BorderRadius.circular(13)),
        child: Symbol(s.emoji),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(subjectName(s.id, app.lang, level), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, height: 1.3, fontWeight: FontWeight.w800)),
          Text(
            row.bonus ? app.tr('نقاط إضافية فوق ${max ~/ 2}', 'Bonus au-dessus de ${max ~/ 2}', 'Bonus above ${max ~/ 2}') : app.tr('المعامل ${row.coefficient}', 'Coefficient ${row.coefficient}', 'Coefficient ${row.coefficient}'),
            style: TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w500, color: look.soft),
          ),
        ]),
      ),
      if (a != null && !single) Tag(mark(double.parse(a.toStringAsFixed(2))), color: gradeColor(a, max), solid: true),
      if (single)
        SizedBox(
          width: 92,
          child: MarkField(
            key: ValueKey('${s.id}exam'),
            label: app.tr('من $max', 'sur $max', 'out of $max'),
            value: marks[2],
            max: max,
            onChanged: (v) => g.setMark(level, stream, sheet, s.id, MarkPart.exam, v),
          ),
        ),
    ]);
    return Pop(
      padding: const EdgeInsets.all(12),
      child: single
          ? head
          : Column(children: [
              head,
              const SizedBox(height: 10),
              Row(children: [
                field(MarkPart.work, app.tr('التقويم', 'Éval.', 'Class')),
                const SizedBox(width: 8),
                field(MarkPart.test, app.tr('الفرض', 'Devoir', 'Test')),
                const SizedBox(width: 8),
                field(MarkPart.exam, app.tr('الاختبار', 'Compo.', 'Exam')),
              ]),
            ]),
    );
  }
}

/// A box for one mark. Accepts "14,5" and "14.5"; anything above the maximum turns red and is not used.
class MarkField extends StatefulWidget {
  const MarkField({super.key, required this.label, required this.value, required this.max, required this.onChanged, this.hint});
  final String label;
  final String? hint;
  final double? value;
  final int max;
  final ValueChanged<double?> onChanged;

  @override
  State<MarkField> createState() => _MarkFieldState();
}

class _MarkFieldState extends State<MarkField> {
  late final _text = TextEditingController(text: widget.value == null ? '' : mark(widget.value!));
  bool _wrong = false;

  @override
  void didUpdateWidget(MarkField old) {
    super.didUpdateWidget(old);
    // Cleared or changed from elsewhere.
    if (!_wrong && widget.value != old.value && widget.value != _parse(_text.text)) {
      _text.text = widget.value == null ? '' : mark(widget.value!);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static double? _parse(String t) => double.tryParse(t.replaceAll(RegExp('[,،٫]'), '.'));

  void _changed(String t) {
    final v = _parse(t), empty = t.trim().isEmpty, wrong = !empty && (v == null || v > widget.max);
    if (wrong != _wrong) setState(() => _wrong = wrong);
    widget.onChanged(wrong ? null : v);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), color = _wrong ? Brand.red : look.line;
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide(color: color, width: 2));
    return TextField(
      controller: _text,
      onChanged: _changed,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,،٫]')), LengthLimitingTextInputFormatter(5)],
      style: TextStyle(fontSize: 18, height: 1.25, fontWeight: FontWeight.w800, color: _wrong ? look.onWash(Brand.red) : look.ink),
      decoration: InputDecoration(
        isDense: true,
        labelText: _wrong ? App.of(context).tr('الأقصى ${widget.max}', 'Max ${widget.max}', 'Max ${widget.max}') : widget.label,
        labelStyle: TextStyle(fontSize: 14, color: _wrong ? look.onWash(Brand.red) : look.soft),
        hintText: widget.hint,
        floatingLabelAlignment: FloatingLabelAlignment.center,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        fillColor: look.page,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: _wrong ? Brand.red : _violet, width: 2.4)),
      ),
    );
  }
}

/// The three terms together, and what is still needed to reach a goal.
class _YearSheet extends StatelessWidget {
  const _YearSheet({super.key, required this.level, required this.stream});
  final String level, stream;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), g = app.grades, max = maxMark(level), goal = g.goal(level, stream);
    final done = g.termAverages(level, stream), year = g.yearAverage(level, stream);
    return ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
      Pop(
        child: Column(children: [
          for (final (i, sheet) in const [Sheet.term1, Sheet.term2, Sheet.term3].indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            Builder(builder: (context) {
              final r = g.result(level, stream, sheet), typed = g.typedAverage(level, stream, sheet);
              return Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_sheetName(app, level, sheet), style: const TextStyle(fontSize: 16.5, height: 1.35, fontWeight: FontWeight.w800)),
                    Text(
                      r.average == null
                          ? app.tr('اكتب معدلك إن كنت تعرفه', 'Écris ta moyenne si tu la connais', 'Type your average if you know it')
                          : app.tr('محسوب من علاماتك: ${mark(double.parse(r.average!.toStringAsFixed(2)))}', 'Calculée : ${mark(double.parse(r.average!.toStringAsFixed(2)))}', 'From your marks: ${mark(double.parse(r.average!.toStringAsFixed(2)))}'),
                      style: TextStyle(fontSize: 13.5, height: 1.4, fontWeight: FontWeight.w500, color: look.soft),
                    ),
                  ]),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 96,
                  child: MarkField(
                    key: ValueKey(sheet),
                    label: app.tr('من $max', 'sur $max', 'out of $max'),
                    hint: r.average == null || typed != null ? null : r.average!.toStringAsFixed(2),
                    value: typed,
                    max: max,
                    onChanged: (v) => g.setTypedAverage(level, stream, sheet, v),
                  ),
                ),
              ]);
            }),
          ],
        ]),
      ),
      const SizedBox(height: 18),
      SectionTitle(app.tr('هدفي هذه السنة', 'Mon objectif cette année', 'My goal this year')),
      const SizedBox(height: 8),
      ChipRow(padding: EdgeInsets.zero, [
        for (final v in max == 10 ? const [5.0, 6.0, 7.0, 8.0, 9.0] : const [10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0])
          PopChip(mark(v), selected: v == goal, color: _violet, onTap: () => g.setGoal(level, stream, v)),
      ]),
      const SizedBox(height: 16),
      _Goal(done: done, year: year, goal: goal, max: max),
      const SizedBox(height: 14),
      Text(
        app.tr('المعدل السنوي = (الفصل 1 + الفصل 2 + الفصل 3) ÷ 3', 'Moyenne annuelle = (T1 + T2 + T3) ÷ 3', 'Year average = (term 1 + term 2 + term 3) ÷ 3'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13.5, height: 1.5, fontWeight: FontWeight.w500, color: look.soft),
      ),
    ]);
  }
}

class _Goal extends StatelessWidget {
  const _Goal({required this.done, required this.year, required this.goal, required this.max});
  final List<double> done;
  final double? year;
  final double goal;
  final int max;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), left = 3 - done.length, y = year;
    if (y == null) {
      return FennecSays(app.tr('أدخل معدل فصل واحد لأخبرك بما تحتاجه.', 'Donne-moi la moyenne d\'un trimestre et je te dis ce qu\'il te faut.', 'Give me the average of one term and I will tell you what you need.'), size: 80);
    }
    if (left == 0) {
      final ok = y >= goal - 1e-9;
      return _panel(
        ok ? Brand.green : gradeColor(y, max),
        ok ? Mood.cheer : Mood.worried,
        app.tr('معدلك السنوي ${y.toStringAsFixed(2)}', 'Moyenne annuelle : ${y.toStringAsFixed(2)}', 'Year average: ${y.toStringAsFixed(2)}'),
        ok ? app.tr('بلغت هدفك ${mark(goal)}، مبروك!', 'Objectif ${mark(goal)} atteint, bravo !', 'You reached your goal of ${mark(goal)}!') : app.tr('ينقصك ${mark(_up(goal - y))} لبلوغ ${mark(goal)}.', 'Il manque ${mark(_up(goal - y))} pour ${mark(goal)}.', '${mark(_up(goal - y))} short of ${mark(goal)}.'),
      );
    }
    final need = neededPerTerm(goal, done), best = (done.fold(0.0, (a, b) => a + b) + left * max) / 3;
    final terms = left == 1 ? app.tr('في الفصل المتبقي', 'au dernier trimestre', 'in the last term') : app.tr('في كل من الفصلين المتبقيين', 'à chacun des deux trimestres restants', 'in each of the two remaining terms');
    if (need > max) {
      return _panel(const Color(0xFFC6362F), Mood.worried, app.tr('الهدف ${mark(goal)} لم يعد ممكناً', 'Objectif ${mark(goal)} hors d\'atteinte', '${mark(goal)} is out of reach'),
          app.tr('أعلى معدل سنوي ممكن هو ${best.toStringAsFixed(2)}. اختر هدفاً أقرب.', 'Le maximum possible est ${best.toStringAsFixed(2)}. Choisis un objectif plus proche.', 'The highest possible is ${best.toStringAsFixed(2)}. Pick a closer goal.'));
    }
    if (need <= 0) {
      return _panel(Brand.green, Mood.cheer, app.tr('هدفك مضمون!', 'Objectif assuré !', 'Your goal is safe!'), app.tr('ارفع سقف طموحك واختر هدفاً أعلى.', 'Vise plus haut !', 'Aim higher!'));
    }
    final effort = need * 20 / max;
    final color = effort <= 10 ? Brand.green : effort <= 13 ? const Color(0xFF2C5FE0) : effort <= 16 ? const Color(0xFFB4520F) : const Color(0xFFC6362F);
    return _panel(color, effort > 16 ? Mood.worried : effort <= 10 ? Mood.cheer : Mood.happy, app.tr('تحتاج ${mark(_up(need))}', 'Il te faut ${mark(_up(need))}', 'You need ${mark(_up(need))}'),
        app.tr('$terms لتنهي السنة بمعدل ${mark(goal)}.', '$terms pour finir à ${mark(goal)}.', '$terms to finish with ${mark(goal)}.'));
  }

  Widget _panel(Color color, Mood mood, String title, String text) => Pop(
        color: color,
        child: Row(children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(.24)),
            child: Center(child: Fennec(size: 58, mood: mood)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white)),
              Text(text, style: const TextStyle(fontSize: 15, height: 1.45, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ),
        ]),
      );
}

/// Points of every subject, and the subjects that would raise the average most.
class _Report extends StatelessWidget {
  const _Report({required this.level, required this.stream, required this.sheet});
  final String level, stream;
  final Sheet sheet;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), g = app.grades, max = maxMark(level), single = singleMark(level, sheet);
    final r = g.result(level, stream, sheet), step = max == 10 ? 1.0 : 2.0;
    final rows = g.rows(level, stream, sheet).where((x) => g.average(level, stream, sheet, x.subject) != null).toList();
    final gains = [for (final x in rows) (x, gainOf(x, g.marks(level, stream, sheet, x.subject), r, single: single, max: max, step: step))]..sort((a, b) => b.$2.compareTo(a.$2));
    final top = gains.where((e) => e.$2 >= .005).take(3).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(app.tr('أين تربح أكثر؟', 'Où gagner le plus ?', 'Where to gain most?'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        Text(
          app.tr('إذا رفعت علامة الاختبار بـ ${mark(step)}:', 'Si la note de composition monte de ${mark(step)} :', 'If the exam mark goes up by ${mark(step)}:'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, height: 1.5, fontWeight: FontWeight.w500, color: look.soft),
        ),
        const SizedBox(height: 12),
        for (final (x, gain) in top) ...[
          Pop(
            color: subjectOf(x.subject).color,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Symbol(subjectOf(x.subject).emoji),
              const SizedBox(width: 10),
              Expanded(child: WordText(subjectName(x.subject, app.lang, level), style: const TextStyle(fontSize: 16.5, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white))),
              Text('+${gain.toStringAsFixed(2)}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        SectionTitle(app.tr('كشف النقاط', 'Relevé de notes', 'Marks report')),
        const SizedBox(height: 6),
        for (final x in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: look.line, width: 1.4))),
            child: Row(children: [
              Expanded(child: WordText(subjectName(x.subject, app.lang, level), style: const TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w700))),
              Text(
                '${g.average(level, stream, sheet, x.subject)!.toStringAsFixed(2)} × ${x.coefficient}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: look.soft),
              ),
              SizedBox(
                width: 78 * MediaQuery.textScalerOf(context).scale(1),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text((g.average(level, stream, sheet, x.subject)! * x.coefficient).toStringAsFixed(2),
                      textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}
