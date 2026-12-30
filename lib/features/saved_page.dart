import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/reminders.dart';
import '../data/study_file.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import 'file_tile.dart';
import 'filter_bar.dart';

/// Favourites, recently opened files and files kept on the phone.
class SavedPage extends StatefulWidget {
  const SavedPage({super.key, this.tab = 0});
  final int tab;

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  late int _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('ملفاتي', 'Mes fichiers', 'My files'))),
      bottomNavigationBar: const AdBanner(),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Segments(
            labels: [app.tr('المفضلة', 'Favoris', 'Favourites'), app.tr('الأخيرة', 'Récents', 'Recent'), app.tr('في هاتفي', 'Hors ligne', 'Offline')],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: app.downloads,
            builder: (context, _) {
              final files = switch (_tab) {
                0 => app.progress.favourites.map(app.library.byPath).whereType<StudyFile>().toList(),
                1 => app.progress.recent.map((m) => app.library.byPath(m.path)).whereType<StudyFile>().toList(),
                _ => app.library.files.where(app.downloads.has).toList(),
              };
              if (files.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: FennecSays(
                      switch (_tab) {
                        0 => app.tr('اضغط على القلب بجانب أي ملف ليظهر هنا.', 'Touche le cœur d\'un fichier pour le retrouver ici.', 'Tap the heart on any file to keep it here.'),
                        1 => app.tr('الملفات التي تفتحها تظهر هنا.', 'Les fichiers que tu ouvres apparaissent ici.', 'Files you open appear here.'),
                        _ => app.tr('كل ملف تفتحه يُحفظ هنا ويعمل بدون إنترنت.', 'Chaque fichier ouvert est gardé ici, même sans connexion.', 'Every file you open is kept here and works offline.'),
                      },
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: files.length + 1,
                separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 0 : 9),
                itemBuilder: (_, i) {
                  if (i == 0) return _header(context, app, look, files);
                  final f = files[i - 1];
                  final tile = FileTile(f, key: ValueKey(f.path), showSubject: true, showLevel: f.level != app.settings.level);
                  if (_tab == 0) return tile;
                  return Dismissible(
                    key: ValueKey('$_tab${f.path}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(20)),
                      child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
                    ),
                    onDismissed: (_) => _tab == 1 ? app.progress.forget(f.path) : app.downloads.remove(f),
                    child: tile,
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _header(BuildContext context, App app, Look look, List<StudyFile> files) {
    final style = TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w700, color: look.soft);
    if (_tab != 2) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          [
            countFiles(files.length, app.lang),
            if (_tab == 1) app.tr('اسحب الملف لإزالته من القائمة', 'Glisse un fichier pour l\'enlever', 'Swipe a file to remove it'),
          ].join(' · '),
          style: style,
        ),
      );
    }
    return Row(children: [
      Expanded(
        child: FutureBuilder<int>(
          future: app.downloads.usedKb(),
          builder: (_, s) => Text(
            [countFiles(files.length, app.lang), if ((s.data ?? 0) > 0) sizeLabel(s.data!, app.lang)].join(' · '),
            style: style,
          ),
        ),
      ),
      TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: look.onWash(Brand.red)),
        onPressed: () => _deleteAll(context, app, files),
        icon: const Icon(Icons.delete_sweep_rounded, size: 21),
        label: Text(app.tr('حذف الكل', 'Tout supprimer', 'Delete all')),
      ),
    ]);
  }

  Future<void> _deleteAll(BuildContext context, App app, List<StudyFile> files) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.tr('حذف ${countFiles(files.length, 'ar')} من هاتفك؟', 'Supprimer ${countFiles(files.length, 'fr')} ?', 'Delete ${countFiles(files.length, 'en')} from your phone?')),
        content: Text(app.tr('يمكنك تحميلها من جديد في أي وقت عبر الإنترنت.', 'Tu pourras les télécharger à nouveau.', 'You can download them again at any time.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.tr('إلغاء', 'Annuler', 'Cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.red),
            onPressed: () => Navigator.pop(c, true),
            child: Text(app.tr('حذف', 'Supprimer', 'Delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final f in files) {
      await app.downloads.remove(f);
    }
  }
}
