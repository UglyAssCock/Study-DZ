import 'dart:async';

import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/downloads.dart';
import '../data/reminders.dart';
import '../data/study_file.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Keeps every document of a list on the phone. The number of files and their size are shown first,
/// because this uses the student's mobile data.
Future<void> downloadAll(BuildContext context, List<StudyFile> files, {required String title}) async {
  final app = App.read(context), lang = app.lang;
  final missing = files.where((f) => !app.downloads.has(f)).toList();
  if (missing.isEmpty) {
    toast(context, app.tr('كل هذه الملفات محفوظة في هاتفك', 'Tous ces fichiers sont déjà hors ligne', 'All these files are already on your phone'));
    return;
  }
  final kb = missing.fold<int>(0, (a, f) => a + f.sizeKb);
  final size = sizeLabel(kb, lang);
  final ok = await offerForAd(
    context,
    title: app.tr('تحميل ${countFiles(missing.length, 'ar')}', 'Télécharger ${countFiles(missing.length, 'fr')}', 'Download ${countFiles(missing.length, 'en')}'),
    body: [
      title,
      if (kb > 0) app.tr('الحجم: حوالي $size', 'Taille : environ $size', 'Size: about $size'),
      app.tr('يُفضّل استعمال الواي فاي. شاهد إعلاناً قصيراً لبدء التحميل.', 'Le Wi-Fi est conseillé. Regarde une courte publicité pour commencer.', 'Wi-Fi is best. Watch a short ad to start.'),
    ].join('\n'),
    button: app.tr('شاهد الإعلان وابدأ', 'Voir la pub et commencer', 'Watch the ad and start'),
  );
  if (!ok || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: false,
    builder: (_) => _Running(missing),
  );
}

class _Running extends StatefulWidget {
  const _Running(this.files);
  final List<StudyFile> files;

  @override
  State<_Running> createState() => _RunningState();
}

class _RunningState extends State<_Running> {
  late final App app = App.read(context);
  int _next = 0, _done = 0, _failed = 0;
  bool _stop = false, _over = false;
  DownloadProblem? _why;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    // Three at a time: faster than one by one without choking a slow connection.
    await Future.wait([for (var i = 0; i < 3; i++) _worker()]);
    if (mounted) setState(() => _over = true);
  }

  Future<void> _worker() async {
    while (!_stop && _next < widget.files.length) {
      final f = widget.files[_next++];
      try {
        await app.downloads.get(f);
        _done++;
      } on DownloadException catch (e) {
        if (_stop) return;
        _failed++;
        _why = e.problem;
        // Without a connection or space, the rest would fail too.
        if (e.problem == DownloadProblem.noSpace || (e.problem == DownloadProblem.offline && _failed >= 3)) _stop = true;
      }
      if (mounted) setState(() {});
    }
  }

  void _cancel() {
    _stop = true;
    for (final f in widget.files) {
      app.downloads.cancel(f);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.files.length, look = Look.of(context);
    final text = !_over
        ? app.tr('جارٍ التحميل…', 'Téléchargement…', 'Downloading…')
        : _why == DownloadProblem.noSpace
            ? app.tr('امتلأت ذاكرة الهاتف', 'Mémoire pleine', 'The phone is full')
            : _failed > 0
                ? app.tr('تعذّر تحميل بعض الملفات', 'Certains fichiers ont échoué', 'Some files could not be downloaded')
                : app.tr('اكتمل التحميل', 'Téléchargement terminé', 'Download complete');
    return PopScope(
      canPop: _over,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Ring(total == 0 ? 0 : _done / total,
                size: 104,
                stroke: 11,
                child: Text('$_done/$total', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
            const SizedBox(height: 14),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.35, fontWeight: FontWeight.w800)),
            Text(
              _over
                  ? app.tr('${countFiles(_done, 'ar')} في هاتفك الآن', '${countFiles(_done, 'fr')} hors ligne', '${countFiles(_done, 'en')} now offline')
                  : app.tr('اترك التطبيق مفتوحاً حتى يكتمل', 'Garde l\'application ouverte', 'Keep the app open until it finishes'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, height: 1.5, fontWeight: FontWeight.w500, color: look.soft),
            ),
            const SizedBox(height: 18),
            _over
                ? PopButton(app.tr('حسناً', 'OK', 'OK'), onTap: () => Navigator.pop(context))
                : TextButton(onPressed: _cancel, child: Text(app.tr('إيقاف التحميل', 'Arrêter', 'Stop'))),
          ]),
        ),
      ),
    );
  }
}
