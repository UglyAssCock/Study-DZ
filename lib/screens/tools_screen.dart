import 'package:flutter/material.dart';
import '../main.dart';

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  String? _calcLevel;
  String? _calcStream;
  bool _isOfficialExamMode = false;
  bool _includeSport = true;
  bool _includeAmazigh = false;
  bool _includeArt = false;

  final Map<String, double> _taqwimMarks = {};
  final Map<String, double> _devoirMarks = {};
  final Map<String, double> _examMarks = {};

  int _resetVersion = 0;

  double _getTaqwim(String key, double defaultVal) => _taqwimMarks[key] ?? defaultVal;
  double _getDevoir(String key, double defaultVal) => _devoirMarks[key] ?? defaultVal;
  double _getExam(String key, double defaultVal) => _examMarks[key] ?? defaultVal;

  double _subjectAverage({
    required String key,
    required bool isPrimary,
    required bool isExamCertificateMode,
  }) {
    if (isPrimary) {
      return _getExam(key, 8.0).clamp(0.0, 10.0);
    }
    if (isExamCertificateMode) {
      return _getExam(key, 12.0).clamp(0.0, 20.0);
    }
    final t = _getTaqwim(key, 14.0).clamp(0.0, 20.0);
    final d = _getDevoir(key, 13.0).clamp(0.0, 20.0);
    final ex = _getExam(key, 13.0).clamp(0.0, 20.0);
    return (((t + d) / 2.0) + (ex * 2.0)) / 3.0;
  }

  String _mentionLabel(double avg, bool isPrimary, AppController ctrl) {
    final normalized20 = isPrimary ? (avg * 2.0) :avg;
    if (normalized20 >= 16) {
      return ctrl.tr('التقدير-جيد جداً 🌟 (Très Bien)', 'Mention-Très Bien 🌟', 'Mention-Very Good 🌟');
    }
    if (normalized20 >= 14) {
      return ctrl.tr('التقدير-جيد 👏 (Bien)', 'Mention-Bien 👏', 'Mention-Good 👏');
    }
    if (normalized20 >= 12) {
      return ctrl.tr('التقدير-قريب من الجيد (Assez Bien)', 'Mention-Assez Bien', 'Mention-Fairly Good');
    }
    if (normalized20 >= 10) {
      return ctrl.tr('التقدير: مقبول ✅ (Passable)', 'Mention : Passable ✅', 'Mention: Pass ✅');
    }
    return ctrl.tr('دون المعدل — واصل الاجتهاد 💪', 'Sous la moyenne 💪', 'Below Average 💪');
  }

  void _openThreeTrimesterTargetSetup({
    required BuildContext context,
    required AppController ctrl,
    required String activeLevel,
    required String activeStream,
    required List<String> subjectIds,
    required Map<String, int> coeffsMap,
    required double currentAverage,
    required int totalCoeffs,
    required bool isPrimary,
    required int maxScale,
    required bool effectiveExamMode,
  }) {
    int completedTrimesters = 1;
    final trim1Ctrl = TextEditingController(text: currentAverage.toStringAsFixed(2));
    final trim2Ctrl = TextEditingController(text: currentAverage.toStringAsFixed(2));
    final targetGoalCtrl = TextEditingController(text: isPrimary ? '5.00' :'10.00');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '🎯 حاسبة النجاح السنوي (نظام 3 فصول) + كشف النقاط المتوقع',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF147A42)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'المعدل السنوي الرسمي = (معدل الفصل 1 + معدل الفصل 2 + معدل الفصل 3) ÷ 3',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(
                          value: 1,
                          label: Text('أنهيت الفصل 1 فقط\n(احسب للفصل 2 و 3)', textAlign: TextAlign.center),
                        ),
                        ButtonSegment(
                          value: 2,
                          label: Text('أنهيت الفصل 1 و 2\n(احسب للفصل 3 الحاسم)', textAlign: TextAlign.center),
                        ),
                      ],
                      selected: {completedTrimesters},
                      onSelectionChanged: (s) {
                        setSheetState(() => completedTrimesters = s.first);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: trim1Ctrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'معدل الفصل الأول (من $maxScale)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    if (completedTrimesters == 2) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: trim2Ctrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'معدل الفصل الثاني (من $maxScale)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: targetGoalCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: isPrimary
                            ? 'المعدل السنوي المستهدف (مثلاً 5.00 للنجاح أو 8.00 للامتياز)'
                            : 'المعدل السنوي المستهدف (مثلاً 10.00 للنجاح أو 14.00 لتقدير جيد)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF147A42),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        final t1 = (double.tryParse(trim1Ctrl.text.trim()) ?? currentAverage).clamp(0.0, maxScale.toDouble());
                        final t2 = (double.tryParse(trim2Ctrl.text.trim()) ?? currentAverage).clamp(0.0, maxScale.toDouble());
                        final goal = (double.tryParse(targetGoalCtrl.text.trim()) ?? (isPrimary ? 5.0 : 10.0)).clamp(0.0, maxScale.toDouble());
                        Navigator.pop(ctx);

                        AdHelper.showRewardedAd(
                          context,
                          rewardTitle: 'كشف النقاط المفصل لكل مادة وخطة التحسين',
                          onRewardEarned: () {
                            _showDetailedReportPaperDialog(
                              context: context,
                              ctrl: ctrl,
                              activeLevel: activeLevel,
                              activeStream: activeStream,
                              subjectIds: subjectIds,
                              coeffsMap: coeffsMap,
                              completedTrimesters: completedTrimesters,
                              t1Avg: t1,
                              t2Avg: t2,
                              goalAvg: goal,
                              currentAverage: currentAverage,
                              totalCoeffs: totalCoeffs,
                              isPrimary: isPrimary,
                              maxScale: maxScale,
                              effectiveExamMode: effectiveExamMode,
                            );
                          },
                        );
                      },
                      icon: const Icon(Icons.play_circle_fill, color: Color(0xFFF5B800)),
                      label: const Text(
                        '📄 استخراج ورقة كشف النقاط المفصلة + النصائح (شاهد إعلاناً)',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDetailedReportPaperDialog({
    required BuildContext context,
    required AppController ctrl,
    required String activeLevel,
    required String activeStream,
    required List<String> subjectIds,
    required Map<String, int> coeffsMap,
    required int completedTrimesters,
    required double t1Avg,
    required double t2Avg,
    required double goalAvg,
    required double currentAverage,
    required int totalCoeffs,
    required bool isPrimary,
    required int maxScale,
    required bool effectiveExamMode,
  }) {
    final double rawRequired = completedTrimesters == 1
        ? (((goalAvg * 3.0) - t1Avg) / 2.0)
        : ((goalAvg * 3.0) - (t1Avg + t2Avg));
    final double requiredPerRemainingTerm = rawRequired.clamp(0.0, maxScale.toDouble());
    final double requiredTotalPoints = requiredPerRemainingTerm * totalCoeffs;

    final List<Map<String, dynamic>> subjectRows = [];
    double sumWeightedTargets = 0.0;

    for (final subjId in subjectIds) {
      final key = '${activeLevel}_${activeStream}_${effectiveExamMode}_$subjId';
      final currSubjAvg = _subjectAverage(
        key: key,
        isPrimary: isPrimary,
        isExamCertificateMode: effectiveExamMode,
      );
      final c = coeffsMap[subjId] ?? 1;
      final deltaNeeded = requiredPerRemainingTerm - currentAverage;

      double recSubjAvg;
      if (deltaNeeded > 0) {
        final weightBoost = c >= 4 ? 1.15 : (c >= 3 ? 1.05 : 0.95);
        recSubjAvg = (currSubjAvg + (deltaNeeded * weightBoost)).clamp(
          requiredPerRemainingTerm * 0.85,
          maxScale.toDouble(),
        );
      } else {
        recSubjAvg = currSubjAvg.clamp(requiredPerRemainingTerm, maxScale.toDouble());
      }

      final recTaqwim = (recSubjAvg + 1.0).clamp(0.0, maxScale.toDouble());
      final recDevoir = recSubjAvg.clamp(0.0, maxScale.toDouble());
      final recExam = (((recSubjAvg * 3.0) - ((recTaqwim + recDevoir) / 2.0)) / 2.0).clamp(0.0, maxScale.toDouble());
      final weightedPts = recSubjAvg * c;
      sumWeightedTargets += weightedPts;

      subjectRows.add({
        'id': subjId,
        'title': ctrl.subjectTitle(subjId),
        'coeff': c,
        'current': currSubjAvg,
        'target': recSubjAvg,
        'taqwim': recTaqwim,
        'devoir': recDevoir,
        'exam': recExam,
        'weightedPts': weightedPts,
        'impactPer2Pts': (c * 2.0) / (totalCoeffs == 0 ? 1 : totalCoeffs),
      });
    }

    final prioritySubjects = List<Map<String, dynamic>>.from(subjectRows)
      ..sort((a, b) => ((b['coeff'] as int) * (maxScale - (b['current'] as double)))
          .compareTo((a['coeff'] as int) * (maxScale - (a['current'] as double))));

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Container(
          padding: const EdgeInsets.all(14),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF147A42), Color(0xFF0E5C31)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text(
                      '📋 ورقة كشف النقاط المتوقعة وخطة النجاح (3 فصول)',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      completedTrimesters == 1
                          ? 'معدل الفصل 1: ${t1Avg.toStringAsFixed(2)} | الهدف السنوي: ${goalAvg.toStringAsFixed(2)}\n✅ المعدل المطلوب في كل من الفصل 2 والفصل 3: ${requiredPerRemainingTerm.toStringAsFixed(2)} / $maxScale'
                          : 'معدل ف1: ${t1Avg.toStringAsFixed(2)} | معدل ف2: ${t2Avg.toStringAsFixed(2)} | الهدف السنوي: ${goalAvg.toStringAsFixed(2)}\n✅ المعدل المطلوب في الفصل 3 الحاسم: ${requiredPerRemainingTerm.toStringAsFixed(2)} / $maxScale',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFF5B800), fontWeight: FontWeight.w900, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'مجموع المعاملات: $totalCoeffs • مجموع النقاط المطلوب: ${requiredTotalPoints.toStringAsFixed(2)} نقطة',
                      style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFF5B800), width: 1.4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '💡 خطة التحسين الذكية (بماذا تبدأ المراجعة؟):',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Colors.black87),
                            ),
                            const SizedBox(height: 6),
                            for (final pSubj in prioritySubjects.take(3))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Text(
                                  '🎯 أولوية قصوى — ${pSubj['title']} (معامل ${pSubj['coeff']}): معدلك فيها ${(pSubj['current'] as double).toStringAsFixed(2)}. إذا رفعتها بـ +2 نقاط فقط سيرتفع معدلك الفصلي العام بـ +${(pSubj['impactPer2Pts'] as double).toStringAsFixed(2)} نقطة مباشرة!',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87, height: 1.35),
                                ),
                              ),
                            const Divider(),
                            const Text(
                              '📌 نصيحة ذهبية: اضمن نقاط التقويم المستمر والوظائف المنزلية (16 إلى 18/20) لأنها ترفع معدل المادة حتى لو كان الاختبار صعباً، وحل على الأقل 5 نماذج فروض واختبارات سابقة من التطبيق في مواد المعاملات الكبيرة.',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF0E4B29), fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '📊 ورقة كشف النقاط التفصيلية المطلوبة في كل مادة:',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      for (final row in subjectRows)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF147A42).withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${row['title']} (المعامل: ${row['coeff']})',
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Colors.black87),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF147A42),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'المعدل المطلوب: ${(row['target'] as double).toStringAsFixed(2)}/$maxScale',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isPrimary
                                    ? '• مستواك الحالي: ${(row['current'] as double).toStringAsFixed(2)}/10  ⬅️  العلامة المطلوبة في الاختبار القادم: ${(row['target'] as double).toStringAsFixed(1)} / 10'
                                    : '• العلامات المطلوبة: التقويم ${(row['taqwim'] as double).toStringAsFixed(1)}/20  |  الفرض ${(row['devoir'] as double).toStringAsFixed(1)}/20  |  الاختبار ${(row['exam'] as double).toStringAsFixed(1)}/20',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF0E4B29)),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '• مجموع النقاط بالمعامل: ${(row['weightedPts'] as double).toStringAsFixed(2)} نقطة (من أصل ${row['coeff'] * maxScale})',
                                style: const TextStyle(fontSize: 11.5, color: Colors.black54, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '✅ المجموع العام المتوقع في كشف النقاط: ${sumWeightedTargets.toStringAsFixed(2)} نقطة ÷ $totalCoeffs معاملات = ${(sumWeightedTargets / (totalCoeffs == 0 ? 1 : totalCoeffs)).toStringAsFixed(2)} / $maxScale',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF147A42), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF147A42)),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق وحفظ كشف النقاط'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final activeLevel = _calcLevel ?? ctrl.currentProfile.levelCode;
    final isPrimary = activeLevel.endsWith('AP');
    final is1AS = activeLevel == '1AS';
    final is2AS3AS = activeLevel == '2AS' || activeLevel == '3AS';
    final canHaveOfficialExamMode = activeLevel == '4AM' || activeLevel == '3AS';
    final effectiveExamMode = canHaveOfficialExamMode && _isOfficialExamMode;

    final streams = is1AS ? AppController.streams1AS : AppController.streams2AS3AS;
    String activeStream = _calcStream ?? ctrl.currentProfile.streamCode;
    if ((is1AS || is2AS3AS) && !streams.any((s) => s['code'] == activeStream)) {
      activeStream = streams.first['code']!;
    }

    final coeffsMap = ctrl.getCoefficientsForLevel(
      activeLevel,
      activeStream,
      includeSport: _includeSport,
      includeAmazigh: _includeAmazigh,
      includeArt: _includeArt,
    );

    if (effectiveExamMode && activeLevel == '4AM') {
      coeffsMap.remove('cs');
    }

    final subjectIds = coeffsMap.keys.toList();

    int totalCoeffs = 0;
    double totalPoints = 0.0;

    for (final subjId in subjectIds) {
      final key = '${activeLevel}_${activeStream}_${effectiveExamMode}_$subjId';
      final sAvg = _subjectAverage(
        key: key,
        isPrimary: isPrimary,
        isExamCertificateMode: effectiveExamMode,
      );
      final c = coeffsMap[subjId] ?? 1;

      if (effectiveExamMode && activeLevel == '4AM' && subjId == 'art') {
        if (sAvg > 10.0) {
          totalPoints += (sAvg - 10.0);
        }
      } else {
        totalCoeffs += c;
        totalPoints += sAvg * c;
      }
    }

    final finalAverage = totalCoeffs == 0 ? 0.0 : totalPoints / totalCoeffs;
    final maxScale = isPrimary ? 10 : 20;

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calculate_rounded, color: Color(0xFFF5B800), size: 26),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                ctrl.tr('حاسبة المعدل الدراسي', 'Calculateur de Moyenne', 'Average Calculator'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: AppController.allLevels.map((lvl) {
                        final code = lvl['code']!;
                        final selected = code == activeLevel;
                        return Padding(
                          padding: const EdgeInsets.only(left: 6, right: 2),
                          child: ChoiceChip(
                            label: Text(
                              code,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: selected ? Colors.white : const Color(0xFF147A42),
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFF147A42),
                            onSelected: (_) {
                              setState(() {
                                _calcLevel = code;
                                _isOfficialExamMode = false;
                                if (code == '1AS') {
                                  _calcStream = 'TC_ST';
                                } else if (code == '2AS' || code == '3AS') {
                                  _calcStream = 'SE';
                                } else {
                                  _calcStream = '';
                                }
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: activeLevel,
                    decoration: InputDecoration(
                      labelText: ctrl.tr('السنة الدراسية', 'Niveau scolaire', 'Grade Level'),
                      prefixIcon: const Icon(Icons.school, color: Color(0xFF147A42)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    items: AppController.allLevels
                        .map((lvl) => DropdownMenuItem<String>(
                              value: lvl['code']!,
                              child: Text(ctrl.tr(lvl['ar']!, lvl['fr']!, lvl['en'])),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _calcLevel = val;
                          _isOfficialExamMode = false;
                          if (val == '1AS') {
                            _calcStream = 'TC_ST';
                          } else if (val == '2AS' || val == '3AS') {
                            _calcStream = 'SE';
                          } else {
                            _calcStream = '';
                          }
                        });
                      }
                    },
                  ),
                  if (is1AS || is2AS3AS) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: activeStream,
                      decoration: InputDecoration(
                        labelText: ctrl.tr('الشعبة / الجذع المشترك', 'Filière', 'Stream'),
                        prefixIcon: const Icon(Icons.account_tree_outlined, color: Color(0xFF147A42)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      items: streams
                          .map((s) => DropdownMenuItem<String>(
                                value: s['code']!,
                                child: Text(ctrl.tr(s['ar']!, s['fr']!, s['en'])),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _calcStream = val);
                        }
                      },
                    ),
                  ],
                  if (canHaveOfficialExamMode) ...[
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text(ctrl.tr('حساب المعدل الفصلي', 'Moyenne Trimestrielle', 'Term Average')),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(
                            activeLevel == '4AM'
                                ? ctrl.tr('حساب معدل شهادة البيام BEM', 'Moyenne BEM', 'BEM Exam')
                                : ctrl.tr('حساب معدل البكالوريا BAC', 'Moyenne BAC', 'BAC Exam'),
                          ),
                        ),
                      ],
                      selected: {_isOfficialExamMode},
                      onSelectionChanged: (s) {
                        setState(() => _isOfficialExamMode = s.first);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        label: Text(ctrl.tr('تربية بدنية', 'Sport', 'Sport')),
                        selected: _includeSport,
                        onSelected: (v) => setState(() => _includeSport = v),
                      ),
                      if (activeLevel != '1AP' && activeLevel != '2AP')
                        FilterChip(
                          label: Text(ctrl.tr('لغة أمازيغية', 'Amazigh', 'Amazigh')),
                          selected: _includeAmazigh,
                          onSelected: (v) => setState(() => _includeAmazigh = v),
                        ),
                      if (!is2AS3AS)
                        FilterChip(
                          label: Text(ctrl.tr('تربية تشكيلية/موسيقية', 'Art/Musique', 'Art/Music')),
                          selected: _includeArt,
                          onSelected: (v) => setState(() => _includeArt = v),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF147A42).withOpacity(0.3)),
            ),
            child: Text(
              isPrimary
                  ? '📌 طريقة الحساب (الطور الابتدائي): العلامات من 10، والمعدل الفصلي = مجموع علامات المواد ÷ عدد المواد.'
                  : effectiveExamMode
                      ? '📌 طريقة حساب معدل الشهادة الرسمية: (علامة كل مادة × معاملها) ÷ مجموع المعاملات ($totalCoeffs).'
                      : '📌 طريقة حساب معدل المادة (موقع الدراسة الجزائري):\nمعدل المادة = ((التقويم + الفرض) ÷ 2 + الاختبار × 2) ÷ 3  |  المعدل = مجموع النقاط ÷ مجموع المعاملات ($totalCoeffs).',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E4B29),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final subjId in subjectIds)
            _buildEddirasaSubjectCard(
              ctrl: ctrl,
              activeLevel: activeLevel,
              activeStream: activeStream,
              subjId: subjId,
              coeff: coeffsMap[subjId] ?? 1,
              isPrimary: isPrimary,
              isExamCertificateMode: effectiveExamMode,
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF147A42), Color(0xFF0F5E32)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              ctrl.tr('مجموع المعاملات', 'Coefficients', 'Total Coeffs'),
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$totalCoeffs',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              ctrl.tr('مجموع النقاط', 'Total Points', 'Total Points'),
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              totalPoints.toStringAsFixed(2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        ctrl.tr('معدلك المحسوب', 'Votre Moyenne Calculée', 'Your Calculated Average'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${finalAverage.toStringAsFixed(2)} / $maxScale',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF147A42),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _mentionLabel(finalAverage, isPrimary, ctrl),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0E4B29),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ميزة المكافأة 4: حاسبة الفصول الثلاثة + ورقة كشف النقاط التفصيلية وخطة التحسين
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF5B800),
                    foregroundColor: Colors.black87,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    _openThreeTrimesterTargetSetup(
                      context: context,
                      ctrl: ctrl,
                      activeLevel: activeLevel,
                      activeStream: activeStream,
                      subjectIds: subjectIds,
                      coeffsMap: coeffsMap,
                      currentAverage: finalAverage,
                      totalCoeffs: totalCoeffs,
                      isPrimary: isPrimary,
                      maxScale: maxScale,
                      effectiveExamMode: effectiveExamMode,
                    );
                  },
                  icon: const Icon(Icons.assignment_turned_in_rounded),
                  label: const Text(
                    '🎯 كم أحتاج في الفصل 2 و 3 للنجاح؟ (كشف نقاط مفصل + نصائح)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  onPressed: () {
                    setState(() {
                      _taqwimMarks.clear();
                      _devoirMarks.clear();
                      _examMarks.clear();
                      _resetVersion++;
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: Text(ctrl.tr('مسح وإعادة ضبط العلامات', 'Réinitialiser', 'Reset Marks')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildEddirasaSubjectCard({
    required AppController ctrl,
    required String activeLevel,
    required String activeStream,
    required String subjId,
    required int coeff,
    required bool isPrimary,
    required bool isExamCertificateMode,
  }) {
    final key = '${activeLevel}_${activeStream}_${isExamCertificateMode}_$subjId';
    final subjAvg = _subjectAverage(
      key: key,
      isPrimary: isPrimary,
      isExamCertificateMode: isExamCertificateMode,
    );
    final isBemBonusArt = isExamCertificateMode && activeLevel == '4AM' && subjId == 'art';
    final subjPoints = isBemBonusArt
        ? (subjAvg > 10.0 ? subjAvg - 10.0 : 0.0)
        : subjAvg * coeff;

    return Card(
      key: ValueKey('card_${_resetVersion}_$key'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(ctrl.subjectEmoji(subjId), style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ctrl.subjectTitle(subjId),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF147A42).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isBemBonusArt
                        ? 'نقاط إضافية (+10)'
                        : '${ctrl.tr("المعامل", "Coeff", "Coeff")}: $coeff',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Color(0xFF147A42),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (isPrimary || isExamCertificateMode)
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      initialValue: _getExam(key, isPrimary ? 8.0 : 12.0).toString(),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        labelText: isPrimary
                            ? ctrl.tr('علامة الاختبار (/10)', 'Note (/10)', 'Exam (/10)')
                            : ctrl.tr('علامة الشهادة (/20)', 'Note (/20)', 'Exam (/20)'),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onChanged: (v) {
                        final parsed = double.tryParse(v);
                        if (parsed != null) {
                          setState(() {
                            _examMarks[key] = parsed.clamp(0.0, isPrimary ? 10.0 : 20.0);
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${ctrl.tr("النقاط", "Pts", "Pts")}: ${subjPoints.toStringAsFixed(2)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF147A42),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: _getTaqwim(key, 14.0).toString(),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: ctrl.tr('التقويم /20', 'Éval /20', 'CC /20'),
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onChanged: (v) {
                            final p = double.tryParse(v);
                            if (p != null) {
                              setState(() => _taqwimMarks[key] = p.clamp(0.0, 20.0));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: _getDevoir(key, 13.0).toString(),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: ctrl.tr('الفرض /20', 'Devoir /20', 'Test /20'),
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onChanged: (v) {
                            final p = double.tryParse(v);
                            if (p != null) {
                              setState(() => _devoirMarks[key] = p.clamp(0.0, 20.0));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: _getExam(key, 13.0).toString(),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: ctrl.tr('الاختبار /20', 'Examen /20', 'Exam /20'),
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onChanged: (v) {
                            final p = double.tryParse(v);
                            if (p != null) {
                              setState(() => _examMarks[key] = p.clamp(0.0, 20.0));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${ctrl.tr("معدل المادة", "Moyenne matière", "Subject Avg")}: ${subjAvg.toStringAsFixed(2)} / 20',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                            color: Color(0xFF0E4B29),
                          ),
                        ),
                        Text(
                          '${ctrl.tr("المجموع", "Total", "Points")}: ${subjPoints.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            color: Color(0xFF147A42),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
