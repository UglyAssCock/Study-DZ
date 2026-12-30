import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../core/native.dart';
import '../data/curriculum.dart';
import '../data/downloads.dart';
import '../data/plan.dart';
import '../data/streak.dart';
import '../data/study_file.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'celebrate.dart';

/// Opens a document, with a full-screen ad over it if one is ready. When it is closed, the student sees the
/// "goal reached" screen if there is one to show, or the ad that was not ready before.
Future<void> openFile(BuildContext context, StudyFile file, {PlanTask? task}) async {
  final nav = Navigator.of(context), app = App.read(context);
  StudyResult? result;
  app.reading++;
  final closed = nav.push(MaterialPageRoute<void>(builder: (_) => ViewerPage(file, task: task, onStudied: (r) => result = r)));
  final hadAd = app.ads.documentOpened();
  await closed;
  app.reading--;
  app.progress.refresh();
  if (result?.goalReached ?? false) {
    if (nav.mounted) await celebrate(nav.context, result!);
  } else if (!hadAd) {
    app.ads.documentClosed();
  }
}

class ViewerPage extends StatefulWidget {
  const ViewerPage(this.file, {super.key, this.task, this.onStudied});
  final StudyFile file;

  /// The plan task this document was opened for.
  final PlanTask? task;
  final void Function(StudyResult)? onStudied;

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> with WidgetsBindingObserver {
  late final App app;
  final _pages = GlobalKey<_PdfPagesState>();
  File? _local;
  PdfInfo? _pdf;
  Object? _error;
  int _page = 1;

  // Reading time counts while the document is on screen and the student does something with it.
  static const _tick = Duration(seconds: 15), _idleAfter = Duration(minutes: 4);
  late final Timer _clock;
  Duration _read = Duration.zero;
  StudyResult _result = const StudyResult();
  DateTime _touched = DateTime.now();
  bool _visible = true, _finished = false, _taskDone = false;

  @override
  void initState() {
    super.initState();
    app = App.read(context);
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(_tick, (_) {
      if (_visible && _local != null && DateTime.now().difference(_touched) < _idleAfter) _count(_tick);
    });
    _open();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _visible = state == AppLifecycleState.resumed;

  @override
  void dispose() {
    _finish();
    _clock.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (!widget.file.isImage) Native.closePdf();
    super.dispose();
  }

  /// Saved at once, so the time is not lost when Android closes the app in the background.
  void _count(Duration time) {
    _read += time;
    final r = app.streak.add(time);
    if (r.goalReached) _result = r;
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    if (_taskDone) {
      final t = widget.task!;
      app.planner.toggle(app.now(), t);
      _count(Duration(minutes: t.minutes) - _read); // the rest of the task's length, if any
    }
    widget.onStudied?.call(_result);
  }

  Future<void> _open() async {
    setState(() => _error = null);
    try {
      final file = await app.downloads.get(widget.file);
      var pages = 1;
      if (!widget.file.isImage) {
        final pdf = await Native.openPdf(file.path);
        if (pdf.pages == 0) throw const FormatException();
        pages = pdf.pages;
        _pdf = pdf;
      }
      if (!mounted) return;
      app.progress.opened(widget.file.path, pages, app.now());
      _page = (app.progress.markOf(widget.file.path)?.page ?? 1).clamp(1, pages);
      setState(() => _local = file);
    } catch (e) {
      // A damaged copy would fail for ever, so it is removed and can be downloaded again.
      if (e is! DownloadException) await app.downloads.remove(widget.file);
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = App.of(context), look = Look.of(context), f = widget.file, pages = _pdf?.pages ?? 1;
    final fav = a.progress.isFavourite(f.path);
    final (big, small) = f.heading(a.lang);
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _finish();
      },
      child: Scaffold(
        backgroundColor: look.dark ? const Color(0xFF0A0F0C) : const Color(0xFFE3E9E0),
        appBar: AppBar(
          centerTitle: false,
          titleSpacing: 0,
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(big,
                maxLines: f.isOfficial ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: f.isOfficial ? 15.5 : 16.5, height: 1.25, fontWeight: FontWeight.w800)),
            if (!f.isOfficial)
              Text(
                [small, if (f.school.isNotEmpty) f.school else levelOf(f.level).short.of(a.lang), if (f.yearLabel.isNotEmpty) f.yearLabel].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w500, color: look.soft),
              ),
          ]),
          actions: [
            IconButton(
              tooltip: a.tr('المفضلة', 'Favoris', 'Favourite'),
              onPressed: () {
                final added = a.progress.toggleFavourite(f.path);
                toast(context, added ? a.tr('أُضيف إلى المفضلة', 'Ajouté aux favoris', 'Added to favourites') : a.tr('أُزيل من المفضلة', 'Retiré des favoris', 'Removed from favourites'));
              },
              icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: fav ? const Color(0xFFE5406B) : look.ink),
            ),
            if (_local != null)
              IconButton(
                tooltip: a.tr('حفظ نسخة للطباعة', 'Enregistrer pour imprimer', 'Save a copy to print'),
                onPressed: _savePrintCopy,
                icon: const Icon(Icons.print_rounded),
              ),
          ],
        ),
        body: _error != null
            ? _problem(a)
            : _local == null
                ? _loading(a)
                : Listener(
                    onPointerDown: (_) => _touched = DateTime.now(),
                    child: f.isImage
                        ? InteractiveViewer(maxScale: 5, child: Center(child: Image.file(_local!, cacheWidth: 2000, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 60, color: Color(0xFF9AA79D)))))
                        : Stack(children: [
                            PdfPages(
                              key: _pages,
                              path: _local!.path,
                              info: _pdf!,
                              initialPage: _page,
                              onPage: (p) {
                                app.progress.atPage(f.path, p);
                                setState(() => _page = p);
                              },
                            ),
                            PositionedDirectional(
                              start: 0,
                              end: 0,
                              bottom: 14 + MediaQuery.paddingOf(context).bottom,
                              child: Center(child: _pill(a, pages)),
                            ),
                          ]),
                  ),
        bottomNavigationBar: widget.task == null || _local == null ? null : _taskBar(a, look),
      ),
    );
  }

  Widget _pill(App a, int pages) => Semantics(
        button: pages > 1,
        label: a.tr('الصفحة $_page من $pages', 'Page $_page sur $pages', 'Page $_page of $pages'),
        excludeSemantics: true,
        child: Material(
          color: Brand.ink.withOpacity(.86),
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: pages > 1 ? () => _jump(a, pages) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              child: Text('$_page / $pages',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: Colors.white, fontSize: 15.5, height: 1.3, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      );

  Widget _taskBar(App a, Look look) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: PopButton(
            a.tr('أنهيت المهمة', 'Tâche terminée', 'Task done'),
            icon: Icons.check_circle_rounded,
            onTap: () {
              _taskDone = !a.planner.isDone(a.now(), widget.task!);
              Navigator.pop(context);
            },
          ),
        ),
      );

  Widget _loading(App a) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: ListenableBuilder(
            listenable: a.downloads,
            builder: (context, _) {
              final d = a.downloads.active(widget.file);
              if (d == null) return const CircularProgressIndicator();
              return ValueListenableBuilder<double?>(
                valueListenable: d.progress,
                builder: (context, v, _) => Column(mainAxisSize: MainAxisSize.min, children: [
                  Ring(v ?? 0, size: 116, stroke: 11, child: const Fennec(size: 66)),
                  const SizedBox(height: 16),
                  Text(
                    v == null ? a.tr('جارٍ الاتصال…', 'Connexion…', 'Connecting…') : a.tr('جارٍ التحميل ${(v * 100).round()}%', 'Téléchargement ${(v * 100).round()} %', 'Downloading ${(v * 100).round()}%'),
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  if (widget.file.sizeKb > 0) Text(sizeLabel(widget.file.sizeKb, a.lang), style: TextStyle(color: Look.of(context).soft)),
                  const SizedBox(height: 4),
                  Text(a.tr('بعدها يفتح بدون إنترنت', 'Ensuite, il s\'ouvre hors ligne', 'After that it opens offline'), style: TextStyle(color: Look.of(context).soft)),
                  TextButton(
                    onPressed: () {
                      a.downloads.cancel(widget.file);
                      Navigator.pop(context);
                    },
                    child: Text(a.tr('إلغاء', 'Annuler', 'Cancel')),
                  ),
                ]),
              );
            },
          ),
        ),
      );

  Widget _problem(App a) {
    final e = _error;
    final text = switch (e is DownloadException ? e.problem : null) {
      DownloadProblem.offline || DownloadProblem.cancelled => a.tr('لم يكتمل التحميل. تأكد من الإنترنت ثم أعد المحاولة.', 'Téléchargement interrompu. Vérifie ta connexion et réessaie.', 'The download did not finish. Check your connection and try again.'),
      DownloadProblem.missing => a.tr('هذا الملف لم يعد متوفراً.', 'Ce fichier n\'est plus disponible.', 'This file is no longer available.'),
      DownloadProblem.noSpace => a.tr('لا توجد مساحة كافية في الهاتف. احذف بعض الملفات المحفوظة.', 'Plus assez d\'espace. Supprime quelques fichiers hors ligne.', 'Not enough space on the phone. Delete some saved files.'),
      _ => a.tr('تعذّر فتح هذا الملف. أعد المحاولة لتحميله من جديد.', 'Impossible d\'ouvrir ce fichier. Réessaie pour le télécharger à nouveau.', 'This file could not be opened. Try again to download a fresh copy.'),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: FennecSays(text, mood: Mood.worried, action: a.tr('إعادة المحاولة', 'Réessayer', 'Try again'), onAction: _open),
      ),
    );
  }

  void _jump(App a, int pages) {
    var target = _page.toDouble();
    showSheet<void>(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(a.tr('الذهاب إلى الصفحة ${target.round()}', 'Aller à la page ${target.round()}', 'Go to page ${target.round()}'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Row(children: [
              IconButton(onPressed: target > 1 ? () => set(() => target--) : null, icon: const Icon(Icons.remove_circle_outline_rounded, size: 30)),
              Expanded(
                child: Slider(value: target, min: 1, max: pages.toDouble(), divisions: pages - 1, onChanged: (v) => set(() => target = v.roundToDouble())),
              ),
              IconButton(onPressed: target < pages ? () => set(() => target++) : null, icon: const Icon(Icons.add_circle_outline_rounded, size: 30)),
            ]),
            const SizedBox(height: 8),
            PopButton(a.tr('انتقال', 'Aller', 'Go'), onTap: () {
              Navigator.pop(c);
              _pages.currentState?.goTo(target.round());
            }),
          ]),
        ),
      ),
    );
  }

  Future<void> _savePrintCopy() async {
    final a = app;
    final ok = await offerForAd(
      context,
      title: a.tr('حفظ نسخة للطباعة', 'Enregistrer une copie à imprimer', 'Save a copy to print'),
      body: a.tr(
        'نضع الملف في مجلد Download بهاتفك لتطبعه أو ترسله إلى المكتبة. شاهد إعلاناً قصيراً لحفظ النسخة.',
        'Le fichier est copié dans le dossier Download pour l\'imprimer ou l\'envoyer. Regarde une courte publicité pour l\'enregistrer.',
        'The file is copied to your Download folder so you can print or send it. Watch a short ad to save it.',
      ),
      button: a.tr('شاهد الإعلان واحفظ', 'Voir la pub et enregistrer', 'Watch the ad and save'),
    );
    if (!ok || !mounted) return;
    final mime = switch (widget.file.path.split('.').last.toLowerCase()) { 'pdf' => 'application/pdf', 'png' => 'image/png', 'webp' => 'image/webp', _ => 'image/jpeg' };
    SavedCopy? copy;
    var denied = false;
    try {
      copy = await Native.saveToDownloads(_local!.path, printName(widget.file, a.lang), mime);
    } on PlatformException catch (e) {
      denied = e.code == 'DENIED';
    } catch (_) {}
    if (!mounted) return;
    final saved = copy;
    await showSheet<void>(
      context,
      (c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: saved == null
            ? FennecSays(
                denied
                    ? a.tr('لم يُحفظ الملف، لأن التطبيق يحتاج إذن الوصول إلى مجلد Download.', 'Non enregistré : l\'application a besoin de l\'accès au dossier Download.', 'Not saved: the app needs permission to use the Download folder.')
                    : a.tr('لم يُحفظ الملف. تأكد من وجود مساحة كافية ثم أعد المحاولة.', 'Non enregistré. Vérifie l\'espace libre et réessaie.', 'Not saved. Check the free space and try again.'),
                mood: Mood.worried,
              )
            : SavedCopyView(saved, mime),
      ),
    );
  }
}

/// The name of the copy for printing: "الرياضيات - علوم تجريبية - BAC 2026.pdf",
/// "الرياضيات - اختبار الفصل الأول - ثانوية النصر - 3AS - 2023-2024.pdf".
///
/// A Latin word stands right before the year. Otherwise the phone turns the end of an Arabic name
/// around and shows "pdf.2020-2019".
String printName(StudyFile f, String lang) {
  final start = [
    subjectName(f.subject, lang, f.level),
    if (!f.isOfficial) f.title(lang) else if (f.stream != 'ALL') streamName(f.stream, lang) else if (f.level == '5AP') f.exam(lang),
    if (f.school.isNotEmpty) f.school else if (!f.isOfficial && f.number.isNotEmpty) f.number,
  ].join(' - ').replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]+'), '-');
  final end = f.isOfficial
      ? '${switch (f.level) { '3AS' => 'BAC', '4AM' => 'BEM', _ => f.level }} ${f.year}'
      : [f.level, if (f.year != null) '${f.year}-${f.year! + 1}'].join(' - ');
  final room = 100 - end.length; // letters, because Android refuses very long names
  return '${start.length > room ? start.substring(0, room).trim() : start} - $end.${f.path.split('.').last.toLowerCase()}';
}

/// Says where the copy for printing is, and opens or sends it.
class SavedCopyView extends StatefulWidget {
  const SavedCopyView(this.copy, this.mime, {super.key});
  final SavedCopy copy;
  final String mime;

  @override
  State<SavedCopyView> createState() => _SavedCopyViewState();
}

class _SavedCopyViewState extends State<SavedCopyView> {
  bool _noApp = false;

  Future<void> _start(Future<bool> started) async {
    final ok = await started;
    if (mounted) setState(() => _noApp = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final a = App.of(context), look = Look.of(context), place = widget.copy.place, cut = place.lastIndexOf('/');
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(a.tr('الملف محفوظ في هاتفك', 'Le fichier est enregistré', 'The file is on your phone'),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      // On two lines, because an Arabic name after Latin folders gets mixed up on one.
      Text(place.substring(cut + 1), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.5)),
      if (cut > 0)
        Text(place.substring(0, cut), textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 14, height: 1.5, color: look.soft)),
      const SizedBox(height: 16),
      PopButton(a.tr('فتح الملف للطباعة', 'Ouvrir pour imprimer', 'Open to print'),
          icon: Icons.print_rounded, onTap: () => _start(Native.openSaved(widget.copy.uri, widget.mime))),
      const SizedBox(height: 10),
      PopButton(a.tr('إرسال', 'Envoyer', 'Send'),
          icon: Icons.share_rounded, color: look.card, textColor: look.ink, onTap: () => _start(Native.shareSaved(widget.copy.uri, widget.mime))),
      if (_noApp)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Semantics(
            liveRegion: true,
            child: Text(
              a.tr('لا يوجد في هاتفك تطبيق لفتح هذا الملف.', 'Aucune application de ton téléphone ne peut ouvrir ce fichier.', 'No app on your phone can open this file.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w700, color: look.dark ? const Color(0xFFFF9B8F) : Brand.red),
            ),
          ),
        ),
    ]);
  }
}

/// The pages of a PDF in one scrolling column, with pinch and double-tap zoom.
///
/// Only the pages around the visible one exist in memory. They are drawn by Android one at a time, the
/// nearest first, so scrolling quickly through a long book does not queue up work.
class PdfPages extends StatefulWidget {
  const PdfPages({super.key, required this.path, required this.info, required this.initialPage, required this.onPage});
  final String path;
  final PdfInfo info;
  final int initialPage;
  final ValueChanged<int> onPage;

  @override
  State<PdfPages> createState() => _PdfPagesState();
}

class _Drawn {
  _Drawn(this.bytes, this.width);
  final Uint8List bytes;
  final int width;
}

class _PdfPagesState extends State<PdfPages> with SingleTickerProviderStateMixin {
  static const _gap = 10.0, _maxZoom = 4.0, _keep = 7;

  final _drawn = <int, _Drawn>{};
  final _failed = <int>{};
  ScrollController? _v;
  final _h = ScrollController();
  bool _drawing = false;
  double _zoom = 1, _width = 0, _height = 0, _ratio = 1;
  late int _page = widget.initialPage;
  int? _cacheBefore;

  // Pinch in progress: how much it adds to the zoom, around which point, moved by how much.
  final _fingers = <int, Offset>{};
  double _live = 1, _startSpan = 1;
  Offset _focus = Offset.zero, _shift = Offset.zero;
  bool _pinching = false;
  late final AnimationController _anim;
  Offset _doubleTap = Offset.zero;

  double get _extent => (_width / widget.info.aspect + _gap) * _zoom;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));
    // Decoded pages are large. The usual 100 MB cache is too much for a phone with little memory.
    final cache = PaintingBinding.instance.imageCache;
    _cacheBefore = cache.maximumSizeBytes;
    cache.maximumSizeBytes = 56 << 20;
  }

  @override
  void dispose() {
    _anim.dispose();
    _v?.dispose();
    _h.dispose();
    PaintingBinding.instance.imageCache.maximumSizeBytes = _cacheBefore!;
    super.dispose();
  }

  void goTo(int page) {
    final v = _v;
    if (v == null || !v.hasClients) return;
    v.jumpTo(((page - 1) * _extent).clamp(0, v.position.maxScrollExtent));
  }

  void _scrolled() {
    final v = _v;
    if (v == null || !v.hasClients || _extent <= 0) return;
    final last = v.offset >= v.position.maxScrollExtent - 1;
    final p = last ? widget.info.pages : ((v.offset + _height * .4) / _extent).floor().clamp(0, widget.info.pages - 1) + 1;
    if (p != _page) {
      _page = p;
      widget.onPage(p);
    }
    _draw();
  }

  /// Pixels to draw a page with: sharp on this screen, more when zoomed in, never excessive.
  int _wanted() => math.min((_width * _ratio * math.max(1, _zoom)).round(), _zoom > 1.2 ? 2400 : 1440).clamp(480, 2400);

  Future<void> _draw() async {
    if (_drawing || !mounted || _width == 0) return;
    _drawing = true;
    try {
      while (mounted) {
        final v = _v;
        if (v == null || !v.hasClients) return;
        final first = (v.offset / _extent).floor(), last = ((v.offset + _height) / _extent).floor();
        final want = _wanted();
        int? next;
        for (final i in [for (var i = first; i <= last; i++) i, last + 1, first - 1, last + 2]) {
          if (i < 0 || i >= widget.info.pages || _failed.contains(i)) continue;
          final visible = i >= first && i <= last, have = _drawn[i];
          if (have == null || (visible && have.width < want * .75)) {
            next = i;
            break;
          }
        }
        if (next == null) return;
        final visible = next >= first && next <= last;
        final width = visible ? want : math.min(want, 1440);
        try {
          final bytes = await Native.renderPage(widget.path, next, width);
          if (bytes == null) throw const FormatException();
          _drawn[next] = _Drawn(bytes, width);
        } catch (_) {
          final old = _drawn[next];
          old == null ? _failed.add(next) : _drawn[next] = _Drawn(old.bytes, width); // keep the less sharp one
        }
        while (_drawn.length > _keep) {
          final centre = _page - 1;
          _drawn.remove(_drawn.keys.reduce((a, b) => (a - centre).abs() >= (b - centre).abs() ? a : b));
        }
        if (mounted) setState(() {});
      }
    } finally {
      _drawing = false;
    }
  }

  // ---- Zoom --------------------------------------------------------------------------------------

  void _down(PointerDownEvent e) {
    _fingers[e.pointer] = e.localPosition;
    if (_fingers.length != 2 || _anim.isAnimating) return;
    final p = _fingers.values.toList();
    _startSpan = math.max(20, (p[0] - p[1]).distance);
    setState(() {
      _pinching = true;
      _focus = (p[0] + p[1]) / 2;
      _shift = Offset.zero;
      _live = 1;
    });
  }

  void _move(PointerMoveEvent e) {
    if (!_fingers.containsKey(e.pointer)) return;
    _fingers[e.pointer] = e.localPosition;
    if (!_pinching || _fingers.length < 2) return;
    final p = _fingers.values.take(2).toList();
    setState(() {
      _live = ((p[0] - p[1]).distance / _startSpan).clamp(.7 / _zoom, _maxZoom / _zoom);
      _shift = (p[0] + p[1]) / 2 - _focus;
    });
  }

  void _up(PointerEvent e) {
    _fingers.remove(e.pointer);
    if (_pinching && _fingers.length < 2) _commit();
  }

  /// Turns the temporary magnification into the real size of the pages, keeping the same spot in place.
  void _commit() {
    final target = (_zoom * _live).clamp(1.0, _maxZoom), k = target / _zoom, v = _v!;
    final to = _focus + _shift;
    v.position.correctPixels(math.max(0, (v.offset + _focus.dy) * k - to.dy));
    _h.position.correctPixels(((_h.offset + _focus.dx) * k - to.dx).clamp(0, _width * (target - 1)));
    setState(() {
      _zoom = target;
      _live = 1;
      _shift = Offset.zero;
      _pinching = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrolled());
  }

  void _toggleZoom() {
    if (_pinching || _anim.isAnimating) return;
    final to = _zoom > 1.05 ? 1.0 : 2.2;
    _focus = _doubleTap;
    _shift = Offset.zero;
    final curve = CurvedAnimation(parent: _anim, curve: easeOutStrong);
    void step() => setState(() => _live = 1 + (to / _zoom - 1) * curve.value);
    curve.addListener(step);
    _anim.forward(from: 0).whenComplete(() {
      curve.dispose();
      if (mounted) _commit();
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width = math.min(box.maxWidth, 900.0);
        if (width != _width || box.maxHeight != _height) {
          final first = _width == 0;
          _width = width;
          _height = box.maxHeight;
          _ratio = MediaQuery.devicePixelRatioOf(context);
          if (first) {
            _v = ScrollController(initialScrollOffset: (_page - 1) * _extent)..addListener(_scrolled);
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !first) goTo(_page); // the phone was turned
            _draw();
          });
        }
        final physics = _pinching ? const NeverScrollableScrollPhysics() : const ClampingScrollPhysics();
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: _up,
          child: GestureDetector(
            onDoubleTapDown: (d) => _doubleTap = d.localPosition,
            onDoubleTap: _toggleZoom,
            child: ClipRect(
              child: Transform(
                transform: Matrix4.identity()
                  ..translate(_focus.dx + _shift.dx, _focus.dy + _shift.dy)
                  ..scale(_live)
                  ..translate(-_focus.dx, -_focus.dy),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Center(
                    child: SizedBox(
                      width: width,
                      child: SingleChildScrollView(
                        controller: _h,
                        scrollDirection: Axis.horizontal,
                        physics: physics,
                        child: SizedBox(
                          width: width * _zoom,
                          child: Scrollbar(
                            controller: _v,
                            interactive: true,
                            thickness: 7,
                            radius: const Radius.circular(8),
                            child: ListView.builder(
                              controller: _v,
                              physics: physics,
                              padding: EdgeInsets.only(bottom: 70 + MediaQuery.paddingOf(context).bottom),
                              itemExtent: _extent,
                              itemCount: widget.info.pages,
                              itemBuilder: (_, i) => Padding(padding: EdgeInsets.only(bottom: _gap * _zoom), child: _sheet(i)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      });

  Widget _sheet(int i) {
    final d = _drawn[i];
    return ColoredBox(
      color: Colors.white,
      child: d != null
          ? Image.memory(d.bytes, fit: BoxFit.contain, gaplessPlayback: true, filterQuality: FilterQuality.medium)
          : Center(
              child: _failed.contains(i)
                  ? const Icon(Icons.broken_image_outlined, size: 40, color: Color(0xFF9AA79D))
                  : Text('${i + 1}', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Color(0xFFD3DCD3))),
            ),
    );
  }
}
