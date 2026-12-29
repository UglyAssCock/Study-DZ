import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';

class SubjectsScreen extends StatelessWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CycleLevelsPage(
      cycleCode: 'secondaire',
      titleAr: 'التعليم الثانوي',
      titleFr: 'Enseignement Secondaire',
      titleEn: 'High School',
    );
  }
}

class CycleLevelsPage extends StatelessWidget {
  final String cycleCode;
  final String titleAr;
  final String titleFr;
  final String titleEn;

  const CycleLevelsPage({
    super.key,
    required this.cycleCode,
    required this.titleAr,
    required this.titleFr,
    required this.titleEn,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final levels = AppController.allLevels
        .where((l) => l['cycle'] == cycleCode)
        .toList();

    final archiveCount = ctrl.countArchiveFiles(cycleCode: cycleCode);
    final archiveTitle = cycleCode == 'secondaire'
        ? 'مواضيع البكالوريا ($archiveCount)'
        : cycleCode == 'moyen'
            ? 'مواضيع شهادة التعليم المتوسط BEM ($archiveCount)'
            : 'مواضيع شهادة التعليم الابتدائي 5ème ($archiveCount)';

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Text(ctrl.tr(titleAr, titleFr, titleEn)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final lvl in levels)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LevelSubjectsPage(levelCode: lvl['code']!),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                  decoration: BoxDecoration(
                    color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : const Color(0xFFF9F9F4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF147A42).withOpacity(0.25)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF147A42).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            lvl['code']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: Color(0xFF147A42),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ctrl.tr(lvl['ar']!, lvl['fr']!, lvl['en']),
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF147A42).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '📁 عدد الملفات: ${ctrl.countFilesForLevel(lvl['code']!)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF147A42),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(0xFF147A42),
                        child: Icon(Icons.arrow_forward_ios, color: Colors.white, size: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 4),
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OfficialExamSubjectsPage(
                    cycleCode: cycleCode,
                    archiveTitle: archiveTitle,
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF147A42), Color(0xFF0E5C31)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFF5B800), width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text('🏆', style: TextStyle(fontSize: 32)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          archiveTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'جميع المواضيع الرسمية من سنة 2008 إلى 2026',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFF5B800),
                    child: Icon(Icons.arrow_forward_ios, color: Colors.black87, size: 15),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OfficialExamSubjectsPage extends StatelessWidget {
  final String cycleCode;
  final String archiveTitle;

  const OfficialExamSubjectsPage({
    super.key,
    required this.cycleCode,
    required this.archiveTitle,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final subjectIds = ctrl.getArchiveSubjectsForCycle(cycleCode);

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(title: Text(archiveTitle)),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 1.08,
        ),
        itemCount: subjectIds.length,
        itemBuilder: (context, idx) {
          final subjId = subjectIds[idx];
          final count = ctrl.countArchiveFiles(cycleCode: cycleCode, subjectId: subjId);

          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (cycleCode == 'secondaire') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OfficialExamStreamsPage(
                      cycleCode: cycleCode,
                      subjectId: subjId,
                    ),
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OfficialExamYearsPage(
                      cycleCode: cycleCode,
                      subjectId: subjId,
                      streamCode: 'ALL',
                      headerTitle: ctrl.subjectTitle(subjId),
                    ),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : const Color(0xFFF9F9F4),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF147A42).withOpacity(0.25)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(ctrl.subjectEmoji(subjId), style: const TextStyle(fontSize: 36)),
                  const SizedBox(height: 8),
                  Text(
                    ctrl.subjectTitle(subjId),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF147A42).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count موضوع',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF147A42),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class OfficialExamStreamsPage extends StatelessWidget {
  final String cycleCode;
  final String subjectId;

  const OfficialExamStreamsPage({
    super.key,
    required this.cycleCode,
    required this.subjectId,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final streams = AppController.streams2AS3AS;

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Text('مواضيع البكالوريا - ${ctrl.subjectTitle(subjectId)}'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: streams.length,
        itemBuilder: (context, idx) {
          final s = streams[idx];
          final sCode = s['code']!;
          final sLabel = ctrl.tr(s['ar']!, s['fr']!, s['en']);
          final count = ctrl.countArchiveFiles(
            cycleCode: cycleCode,
            subjectId: subjectId,
            streamCode: sCode,
          );
          final fullCardTitle = 'مواضيع البكالوريا - $sLabel ($count)';

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OfficialExamYearsPage(
                      cycleCode: cycleCode,
                      subjectId: subjectId,
                      streamCode: sCode,
                      headerTitle: fullCardTitle,
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                decoration: BoxDecoration(
                  color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : const Color(0xFFF9F9F4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF147A42).withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: Color(0xFFE8F5E9),
                      child: Text('🎓', style: TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullCardTitle,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${ctrl.subjectTitle(subjectId)} • الدورات من 2008 إلى 2026',
                            style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(0xFF147A42),
                      child: Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class OfficialExamYearsPage extends StatelessWidget {
  final String cycleCode;
  final String subjectId;
  final String streamCode;
  final String headerTitle;

  const OfficialExamYearsPage({
    super.key,
    required this.cycleCode,
    required this.subjectId,
    required this.streamCode,
    required this.headerTitle,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final years = List<int>.generate(19, (i) => 2026 - i);

    String yearLabelFor(int year) {
      if (cycleCode == 'secondaire') return 'شهادة البكالوريا $year';
      if (cycleCode == 'moyen') return 'شهادة التعليم المتوسط $year';
      return 'شهادة التعليم الابتدائي $year';
    }

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(title: Text(headerTitle)),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: years.length,
        itemBuilder: (context, idx) {
          final yr = years[idx];
          final label = yearLabelFor(yr);
          final yrCount = ctrl.getOfficialArchiveItems(
            cycleCode: cycleCode,
            subjectId: subjectId,
            streamCode: streamCode,
            year: yr,
          ).length;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                leading: Container(
                  width: 52,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF147A42).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '$yr',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        color: Color(0xFF147A42),
                      ),
                    ),
                  ),
                ),
                title: Text(
                  '$label ($yrCount)',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                subtitle: Text(
                  '${ctrl.subjectTitle(subjectId)} • موضوع الامتحان الرسمي',
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: const CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0xFF147A42),
                  child: Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                ),
                onTap: () {
                  AdHelper.showInterstitialIfReady();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OfficialExamYearDetailPage(
                        cycleCode: cycleCode,
                        subjectId: subjectId,
                        streamCode: streamCode,
                        year: yr,
                        yearTitle: label,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class OfficialExamYearDetailPage extends StatelessWidget {
  final String cycleCode;
  final String subjectId;
  final String streamCode;
  final int year;
  final String yearTitle;

  const OfficialExamYearDetailPage({
    super.key,
    required this.cycleCode,
    required this.subjectId,
    required this.streamCode,
    required this.year,
    required this.yearTitle,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final items = ctrl.getOfficialArchiveItems(
      cycleCode: cycleCode,
      subjectId: subjectId,
      streamCode: streamCode,
      year: year,
    );

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Text('$yearTitle - ${ctrl.subjectTitle(subjectId)}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => ctrl.refreshCloudCatalog(),
          ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Text(
                  'لا يوجد ملف مرفوع حالياً لـ $yearTitle في مادة ${ctrl.subjectTitle(subjectId)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, idx) {
                final fileItem = Map<String, dynamic>.from(items[idx]);
                final arTitle = ctrl.formatArabicFileTitle(fileItem, idx);
                fileItem['title'] = arTitle;
                final isCached = ctrl.isFileCachedLocally(fileItem);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFF147A42).withOpacity(0.14),
                      child: const Icon(Icons.picture_as_pdf, color: Color(0xFF147A42), size: 26),
                    ),
                    title: Text(
                      arTitle,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    subtitle: Text(
                      isCached
                          ? '✅ محفوظ في الهاتف (يعمل بدون إنترنت)'
                          : '☁️ اضغط لفتح وتحميل الموضوع',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isCached ? const Color(0xFF147A42) : Colors.orange.shade800,
                      ),
                    ),
                    trailing: const CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(0xFF147A42),
                      child: Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FileViewerPage(fileItem: fileItem),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

class LevelSubjectsPage extends StatefulWidget {
  final String levelCode;

  const LevelSubjectsPage({super.key, required this.levelCode});

  @override
  State<LevelSubjectsPage> createState() => _LevelSubjectsPageState();
}

class _LevelSubjectsPageState extends State<LevelSubjectsPage> {
  late String _selectedStream;

  @override
  void initState() {
    super.initState();
    if (widget.levelCode == '1AS') { _selectedStream = 'TC_ST'; } else { _selectedStream = 'SE'; }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final is1AS = widget.levelCode == '1AS';
    final is2AS3AS = widget.levelCode == '2AS' || widget.levelCode == '3AS';
    final streams = is1AS ? AppController.streams1AS : AppController.streams2AS3AS;

    final coeffsMap = ctrl.getCoefficientsForLevel(
      widget.levelCode,
      _selectedStream,
      includeSport: false,
      includeAmazigh: true,
    );
    final subjectIds = coeffsMap.keys.toList();

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Text('${ctrl.levelLabel(widget.levelCode)} (${ctrl.countFilesForLevel(widget.levelCode)})'),
      ),
      body: Column(
        children: [
          if (is1AS || is2AS3AS)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              color: const Color(0xFF147A42).withOpacity(0.08),
              child: DropdownButtonFormField<String>(
                value: _selectedStream,
                decoration: InputDecoration(
                  labelText: ctrl.tr('اختر الشعبة / الجذع المشترك', 'Choisissez la filière', 'Select Stream'),
                  filled: true,
                  fillColor: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : Colors.white,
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
                  if (val != null) setState(() => _selectedStream = val);
                },
              ),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.06,
              ),
              itemCount: subjectIds.length,
              itemBuilder: (context, idx) {
                final subjId = subjectIds[idx];
                final coeff = coeffsMap[subjId] ?? 1;
                final subjCount = ctrl.countFilesForSubject(widget.levelCode, subjId, _selectedStream);

                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubjectTrimestersPage(
                          levelCode: widget.levelCode,
                          streamCode: _selectedStream,
                          subjectId: subjId,
                          coefficient: coeff,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : const Color(0xFFF9F9F4),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF147A42).withOpacity(0.22)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(ctrl.subjectEmoji(subjId), style: const TextStyle(fontSize: 36)),
                        const SizedBox(height: 6),
                        Text(
                          ctrl.subjectTitle(subjId),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF147A42).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '📁 $subjCount ملف',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF147A42),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SubjectTrimestersPage extends StatefulWidget {
  final String levelCode;
  final String streamCode;
  final String subjectId;
  final int coefficient;

  const SubjectTrimestersPage({
    super.key,
    required this.levelCode,
    required this.streamCode,
    required this.subjectId,
    required this.coefficient,
  });

  @override
  State<SubjectTrimestersPage> createState() => _SubjectTrimestersPageState();
}

class _SubjectTrimestersPageState extends State<SubjectTrimestersPage> {
  int _selectedTrimester = 1;
  String _selectedCategory = 'lessons';
  bool _isBulkDownloading = false;
  int _bulkDoneCount = 0;

  Future<void> _downloadAllFolderItems(
    AppController ctrl,
    List<Map<String, dynamic>> items,
  ) async {
    setState(() {
      _isBulkDownloading = true;
      _bulkDoneCount = 0;
    });
    for (final item in items) {
      try {
        await ctrl.downloadAndCacheFile(item);
      } catch (_) {}
      if (mounted) {
        setState(() => _bulkDoneCount++);
      }
    }
    if (mounted) {
      setState(() => _isBulkDownloading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ تم تحميل وحفظ جميع الملفات (${items.length}) للعمل بدون إنترنت!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final items = ctrl.getUploadedStudyItems(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      trimester: _selectedTrimester,
      category: _selectedCategory,
      streamCode: widget.streamCode,
    );

    final lessonsCount = ctrl.countFilesForMergedFolder(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      folderId: 'lessons',
      streamCode: widget.streamCode,
    );
    final examsCount = ctrl.countFilesForMergedFolder(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      folderId: 'exams',
      streamCode: widget.streamCode,
    );
    final booksCount = ctrl.countFilesForMergedFolder(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      folderId: 'books',
      streamCode: widget.streamCode,
    );

    final t1Count = ctrl.countFilesForMergedFolder(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      folderId: 'exams',
      trimester: 1,
      streamCode: widget.streamCode,
    );
    final t2Count = ctrl.countFilesForMergedFolder(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      folderId: 'exams',
      trimester: 2,
      streamCode: widget.streamCode,
    );
    final t3Count = ctrl.countFilesForMergedFolder(
      levelCode: widget.levelCode,
      subjectId: widget.subjectId,
      folderId: 'exams',
      trimester: 3,
      streamCode: widget.streamCode,
    );

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Text('${ctrl.subjectTitle(widget.subjectId)} (${widget.levelCode})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => ctrl.refreshCloudCatalog(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: _buildFolderTab(
                    id: 'lessons',
                    emoji: '📘',
                    label: 'الدروس والملخصات ($lessonsCount)',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildFolderTab(
                    id: 'exams',
                    emoji: '🏆',
                    label: 'الفروض والاختبارات ($examsCount)',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildFolderTab(
                    id: 'books',
                    emoji: '📚',
                    label: 'الكتب ($booksCount)',
                  ),
                ),
              ],
            ),
          ),

          if (_selectedCategory == 'exams')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              color: const Color(0xFF147A42).withOpacity(0.08),
              child: Row(
                children: [
                  _buildTrimesterButton(1, 'الفصل الأول ($t1Count)'),
                  const SizedBox(width: 6),
                  _buildTrimesterButton(2, 'الفصل الثاني ($t2Count)'),
                  const SizedBox(width: 6),
                  _buildTrimesterButton(3, 'الفصل الثالث ($t3Count)'),
                ],
              ),
            ),

          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _isBulkDownloading
                  ? Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'جاري تحميل الملفات بدون إنترنت ($_bulkDoneCount / ${items.length})...',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    )
                  : OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF147A42),
                        side: const BorderSide(color: Color(0xFF147A42), width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        AdHelper.showRewardedAd(
                          context,
                          rewardTitle: 'تحميل جميع ملفات القسم دفعة واحدة',
                          onRewardEarned: () => _downloadAllFolderItems(ctrl, items),
                        );
                      },
                      icon: const Icon(Icons.downloading_rounded),
                      label: Text(
                        '⚡ تحميل جميع ملفات هذا القسم دفعة واحدة بدون إنترنت (${items.length} ملف)',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                      ),
                    ),
            ),

          const Divider(),

          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(26),
                      child: Text(
                        'لا توجد ملفات مرفوعة في هذا القسم حالياً.\nاضغط على زر التحديث (🔄) في الأعلى بعد رفع الملفات.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, idx) {
                      final fileItem = Map<String, dynamic>.from(items[idx]);
                      final arabicName = ctrl.formatArabicFileTitle(fileItem, idx);
                      fileItem['title'] = arabicName;
                      final isPdf = fileItem['type'] == 'pdf';
                      final isCached = ctrl.isFileCachedLocally(fileItem);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFF147A42).withOpacity(0.14),
                            child: Icon(
                              isPdf ? Icons.picture_as_pdf : Icons.image,
                              color: const Color(0xFF147A42),
                              size: 26,
                            ),
                          ),
                          title: Text(
                            arabicName,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              isCached
                                  ? '✅ محفوظ في الهاتف (يعمل بدون إنترنت)'
                                  : '☁️ سحابي • اضغط للتحميل والمطالعة',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCached ? const Color(0xFF147A42) : Colors.orange.shade800,
                              ),
                            ),
                          ),
                          trailing: isCached
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.grey),
                                  onPressed: () => ctrl.deleteCachedFile(fileItem),
                                )
                              : const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Color(0xFF147A42),
                                  child: Icon(Icons.download, color: Colors.white, size: 16),
                                ),
                          onTap: () {
                            AdHelper.showInterstitialIfReady();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FileViewerPage(fileItem: fileItem),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrimesterButton(int trim, String label) {
    final selected = _selectedTrimester == trim;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _selectedTrimester = trim),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF147A42) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF147A42)),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
              color: selected ? Colors.white : const Color(0xFF147A42),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFolderTab({
    required String id,
    required String emoji,
    required String label,
  }) {
    final selected = _selectedCategory == id;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _selectedCategory = id),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFF5B800).withOpacity(0.25)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF147A42) : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FileViewerPage extends StatefulWidget {
  final Map<String, dynamic> fileItem;

  const FileViewerPage({super.key, required this.fileItem});

  @override
  State<FileViewerPage> createState() => _FileViewerPageState();
}

class _FileViewerPageState extends State<FileViewerPage> {
  static const _pdfChannel = MethodChannel('dz.studydz.app/pdf');
  final ScrollController _scrollController = ScrollController();

  File? _localFile;
  int _pageCount = 0;
  int _currentVisiblePage = 1;
  double _itemExtent = 520.0;
  bool _loading = true;
  String? _error;
  bool _initialized = false;

  final Map<int, Uint8List> _pageCache = {};
  final Set<int> _loadingPages = {};
  Future<void> _renderChain = Future.value();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _itemExtent <= 0 || _pageCount == 0) return;
    final page = ((_scrollController.offset + (_itemExtent * 0.35)) / _itemExtent).floor() + 1;
    final clamped = page.clamp(1, _pageCount);
    if (clamped != _currentVisiblePage) {
      setState(() => _currentVisiblePage = clamped);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _prepareAndOpenFile();
    }
  }

  Future<void> _prepareAndOpenFile() async {
    final ctrl = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cachedFile = await ctrl.downloadAndCacheFile(widget.fileItem);
      _localFile = cachedFile;

      if (widget.fileItem['type'] == 'pdf') {
        final count = await _pdfChannel.invokeMethod<int>(
          'getPageCount',
          {'path': cachedFile.path},
        );
        _pageCount = count ?? 0;
        if (_pageCount > 0) {
          setState(() => _loading = false);
          _requestPageRender(0);
          if (_pageCount > 1) _requestPageRender(1);
        } else {
          setState(() {
            _loading = false;
            _error = 'ملف PDF فارغ';
          });
        }
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'تأكد من اتصالك بالإنترنت عند فتح الملف لأول مرة فقط.\n($e)';
      });
    }
  }

  void _requestPageRender(int pageIdx) {
    if (_localFile == null || _pageCache.containsKey(pageIdx) || _loadingPages.contains(pageIdx)) {
      return;
    }
    _loadingPages.add(pageIdx);
    _renderChain = _renderChain.then((_) async {
      if (!mounted || _localFile == null) return;
      try {
        final bytes = await _pdfChannel.invokeMethod<Uint8List>(
          'renderPage',
          {'path': _localFile!.path, 'pageIndex': pageIdx},
        );
        if (mounted && bytes != null) {
          setState(() {
            _pageCache[pageIdx] = bytes;
            if (_pageCache.length > 18) {
              final farKey = _pageCache.keys.firstWhere(
                (k) => (k - (_currentVisiblePage - 1)).abs() > 10,
                orElse: () => _pageCache.keys.first,
              );
              _pageCache.remove(farKey);
            }
          });
        }
      } catch (_) {
      } finally {
        _loadingPages.remove(pageIdx);
      }
    });
  }

  void _jumpToPage(int pageNumber) {
    if (!_scrollController.hasClients || _pageCount == 0) return;
    final target = pageNumber.clamp(1, _pageCount);
    final targetOffset = (target - 1) * _itemExtent;
    _requestPageRender(target - 1);
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    setState(() => _currentVisiblePage = target);
  }

  void _showJumpToPageDialog(BuildContext context) {
    final pageCtrl = TextEditingController(text: '$_currentVisiblePage');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('🔢 الذهاب المباشر إلى صفحة'),
        content: TextField(
          controller: pageCtrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            labelText: 'اكتب رقم الصفحة (من 1 إلى $_pageCount)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onSubmitted: (v) {
            final p = int.tryParse(v.trim());
            Navigator.pop(ctx);
            if (p != null) _jumpToPage(p);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF147A42)),
            onPressed: () {
              final p = int.tryParse(pageCtrl.text.trim());
              Navigator.pop(ctx);
              if (p != null) _jumpToPage(p);
            },
            child: const Text('انتقال الآن'),
          ),
        ],
      ),
    );
  }

  void _triggerPrintExport(BuildContext context, AppController ctrl) {
    AdHelper.showRewardedAd(
      context,
      rewardTitle: 'حفظ ملف الـ PDF في الهاتف للطباعة',
      onRewardEarned: () async {
        final savedPath = await ctrl.exportPdfForPrinting(widget.fileItem);
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('🖨️ تم حفظ الملف للطباعة بنجاح!'),
              content: Text('تم حفظ نسخة PDF جاهزة للطباعة في هاتفك في المسار:\n\n$savedPath'),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('حسناً'),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final title = widget.fileItem['title']?.toString() ?? '';
    final isPdf = widget.fileItem['type'] == 'pdf';

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 15.5)),
        actions: [
          if (isPdf && _pageCount > 1)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => _showJumpToPageDialog(context),
              icon: const Icon(Icons.find_in_page_outlined, color: Color(0xFFF5B800), size: 20),
              label: Text(
                '$_currentVisiblePage/$_pageCount',
                style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ),
          IconButton(
            tooltip: 'حفظ ملف الـ PDF في الهاتف للطباعة',
            icon: const Icon(Icons.print_rounded),
            onPressed: () => _triggerPrintExport(context, ctrl),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('جاري التحميل والحفظ للمطالعة بدون إنترنت...'),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off, size: 52, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _prepareAndOpenFile,
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF147A42),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                              onPressed: () => _triggerPrintExport(context, ctrl),
                              icon: const Icon(Icons.print_rounded, size: 18),
                              label: const Text(
                                '🖨️ حفظ للطباعة',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                              ),
                            ),
                          ),
                          if (isPdf && _pageCount > 1) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF147A42),
                                  side: const BorderSide(color: Color(0xFF147A42), width: 1.5),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                ),
                                onPressed: () => _showJumpToPageDialog(context),
                                icon: const Icon(Icons.pin_outlined, size: 18),
                                label: Text(
                                  'الذهاب لصفحة ($_currentVisiblePage/$_pageCount)',
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: !isPdf
                          ? InteractiveViewer(
                              minScale: 0.8,
                              maxScale: 5.0,
                              child: Center(
                                child: Image.file(_localFile!, fit: BoxFit.contain),
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final pageW = constraints.maxWidth - 20;
                                final pageH = pageW * 1.4142;
                                _itemExtent = pageH + 42;

                                return InteractiveViewer(
                                  minScale: 1.0,
                                  maxScale: 3.5,
                                  child: Scrollbar(
                                    controller: _scrollController,
                                    thumbVisibility: true,
                                    thickness: 6,
                                    radius: const Radius.circular(8),
                                    child: ListView.builder(
                                      controller: _scrollController,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      itemCount: _pageCount,
                                      itemExtent: _itemExtent,
                                      itemBuilder: (context, index) {
                                        _requestPageRender(index);
                                        final imgBytes = _pageCache[index];

                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 12),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(12),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.08),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            children: [
                                              Container(
                                                width: double.infinity,
                                                height: 28,
                                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF147A42),
                                                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                                ),
                                                alignment: Alignment.centerRight,
                                                child: Text(
                                                  'صفحة ${index + 1} من $_pageCount',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: imgBytes != null
                                                    ? Image.memory(
                                                        imgBytes,
                                                        fit: BoxFit.contain,
                                                        width: double.infinity,
                                                      )
                                                    : const Center(
                                                        child: SizedBox(
                                                          width: 28,
                                                          height: 28,
                                                          child: CircularProgressIndicator(strokeWidth: 2.5),
                                                        ),
                                                      ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}
