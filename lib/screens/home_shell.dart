import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import 'subjects_screen.dart';
import 'tools_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _walkthroughChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_walkthroughChecked) {
      _walkthroughChecked = true;
      final ctrl = AppScope.of(context);
      if (!ctrl.hasSeenWalkthrough) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !ctrl.hasSeenWalkthrough) {
            showStudyWalkthrough(context);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final profile = ctrl.currentProfile;
    final avatarEmoji = profile.gender == 'female' ? '👧🏻' : '👦🏻';

    final primCount = ctrl.countFilesForCycle('primaire');
    final moyenCount = ctrl.countFilesForCycle('moyen');
    final secCount = ctrl.countFilesForCycle('secondaire');

    return PopScope(
      canPop: !ctrl.confirmOnExit,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isDrawerOpen == true ||
            _scaffoldKey.currentState?.isEndDrawerOpen == true) {
          Navigator.of(context).pop();
          return;
        }
        final bool? shouldExit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.exit_to_app_rounded, color: Color(0xFF147A42)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ctrl.tr('تأكيد الخروج', 'Confirmer la sortie', 'Confirm Exit'),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                ),
              ],
            ),
            content: Text(
              ctrl.tr(
                'هل تريد الخروج من تطبيق Study DZ؟',
                'Voulez-vous vraiment quitter Study DZ ?',
                'Do you want to exit Study DZ?',
              ),
              style: const TextStyle(fontSize: 15),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(ctrl.tr('إلغاء', 'Annuler', 'Cancel')),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF147A42)),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(ctrl.tr('خروج', 'Quitter', 'Exit')),
              ),
            ],
          ),
        );
        if (shouldExit == true) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
      key: _scaffoldKey,
      drawer: const AppDrawerMenu(),
      endDrawer: const AppDrawerMenu(),
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AppBar(
            backgroundColor: const Color(0xFF147A42),
            leading: IconButton(
              icon: const Icon(Icons.menu, color: Colors.white, size: 28),
              onPressed: () {
                if (ctrl.languageCode == 'ar') {
                  _scaffoldKey.currentState?.openEndDrawer();
                } else {
                  _scaffoldKey.currentState?.openDrawer();
                }
              },
            ),
            title: RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                children: [
                  TextSpan(text: 'Study ', style: TextStyle(color: Colors.white)),
                  TextSpan(text: 'DZ', style: TextStyle(color: Color(0xFFF5B800))),
                  TextSpan(text: ' • ستدي دي زد', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.search, color: Colors.white, size: 28),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GlobalSearchPage()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF147A42), Color(0xFF19874B)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF147A42).withOpacity(0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(avatarEmoji, style: const TextStyle(fontSize: 38)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ctrl.tr(
                            'مرحباً بك مجدداً 👋 يا ${profile.name}',
                            'Bon retour 👋 ${profile.name}',
                            'Welcome back 👋 ${profile.name}',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => _showQuickLevelSelector(context, ctrl),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0E5C31),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🎓 ', style: TextStyle(fontSize: 16)),
                                Flexible(
                                  child: Text(
                                    ctrl.levelLabel(profile.levelCode),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text('▾', style: TextStyle(color: Colors.white, fontSize: 16)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ميزة المكافأة 1: جلسة مراجعة لمدة ساعة بدون إعلانات الإزعاج
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              if (AdHelper.isAdFreeActive) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '✅ وضع عدم الإزعاج مفعّل حالياً (متبقي ${AdHelper.adFreeRemainingMinutes} دقيقة بدون إعلانات)',
                    ),
                  ),
                );
                return;
              }
              AdHelper.showRewardedAd(
                context,
                rewardTitle: 'جلسة مراجعة لمدة 60 دقيقة بدون إعلانات',
                onRewardEarned: () {
                  setState(() {
                    AdHelper.activateOneHourAdFree();
                  });
                  ctrl.refreshUi();
                },
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AdHelper.isAdFreeActive
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AdHelper.isAdFreeActive
                      ? const Color(0xFF147A42)
                      : const Color(0xFFF5B800),
                  width: 1.6,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    AdHelper.isAdFreeActive ? '🛡️' : '🎁',
                    style: const TextStyle(fontSize: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AdHelper.isAdFreeActive
                          ? 'وضع الدراسة بدون إعلانات مفعّل! (متبقي ${AdHelper.adFreeRemainingMinutes} دقيقة)'
                          : 'جلسة مراجعة لمدة ساعة بدون إعلانات الإزعاج (شاهد إعلاناً قصيراً)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const Icon(Icons.play_circle_fill, color: Color(0xFF147A42), size: 26),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          _MainCategoryCard(
            title: ctrl.tr('التعليم الابتدائي', 'Enseignement Primaire', 'Primary School'),
            subtitle: '${ctrl.tr("تصفح المستويات", "Parcourir les niveaux", "Browse Levels")} • $primCount ملف',
            iconWidget: const _BadgeIllustration(emoji: '🎒', bgColor: Color(0xFFE8F5E9)),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CycleLevelsPage(
                    cycleCode: 'primaire',
                    titleAr: 'التعليم الابتدائي',
                    titleFr: 'Enseignement Primaire',
                    titleEn: 'Primary School',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _MainCategoryCard(
            title: ctrl.tr('التعليم المتوسط', 'Enseignement Moyen (CEM)', 'Middle School (CEM)'),
            subtitle: '${ctrl.tr("تصفح المستويات", "Parcourir les niveaux", "Browse Levels")} • $moyenCount ملف',
            iconWidget: const _BadgeIllustration(emoji: '📝', bgColor: Color(0xFFE8F5E9)),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CycleLevelsPage(
                    cycleCode: 'moyen',
                    titleAr: 'التعليم المتوسط',
                    titleFr: 'Enseignement Moyen',
                    titleEn: 'Middle School',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _MainCategoryCard(
            title: ctrl.tr('التعليم الثانوي', 'Enseignement Secondaire', 'High School (BAC)'),
            subtitle: '${ctrl.tr("تصفح المستويات", "Parcourir les niveaux", "Browse Levels")} • $secCount ملف',
            iconWidget: const _BadgeIllustration(emoji: '🎓', bgColor: Color(0xFFE8F5E9)),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CycleLevelsPage(
                    cycleCode: 'secondaire',
                    titleAr: 'التعليم الثانوي',
                    titleFr: 'Enseignement Secondaire',
                    titleEn: 'High School',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _MainCategoryCard(
            title: ctrl.tr('حاسبة المعدل', 'Calculateur de Moyenne', 'Average Calculator'),
            subtitle: ctrl.tr('احسب معدلك', 'Calculez votre moyenne', 'Calculate your GPA'),
            iconWidget: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: Icon(
                  Icons.calculate_rounded,
                  size: 46,
                  color: Color(0xFF147A42),
                ),
              ),
            ),
            onTap: () {
              AdHelper.showInterstitialIfReady();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ToolsScreen()),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
    );
  }

  void _showQuickLevelSelector(BuildContext context, AppController ctrl) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final p = ctrl.currentProfile;
            final is1AS = p.levelCode == '1AS';
            final is2AS3AS = p.levelCode == '2AS' || p.levelCode == '3AS';
            final streams = is1AS ? AppController.streams1AS : AppController.streams2AS3AS;

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ctrl.tr('اختر سنتك الدراسية الحالية', 'Choisissez votre niveau', 'Select Current Grade'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: p.levelCode,
                    decoration: InputDecoration(
                      labelText: ctrl.tr('المستوى الدراسي', 'Niveau', 'Level'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    items: AppController.allLevels
                        .map((lvl) => DropdownMenuItem<String>(
                              value: lvl['code']!,
                              child: Text(ctrl.tr(lvl['ar']!, lvl['fr']!, lvl['en'])),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        p.levelCode = val;
                        if (val == '1AS') {
                          p.streamCode = 'TC_ST';
                        } else if (val == '2AS' || val == '3AS') {
                          if (p.streamCode.isEmpty || p.streamCode.startsWith('TC_')) {
                            p.streamCode = 'SE';
                          }
                        }
                        ctrl.saveState();
                        setModalState(() {});
                      }
                    },
                  ),
                  if (is1AS || is2AS3AS) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: streams.any((s) => s['code'] == p.streamCode)
                          ? p.streamCode
                          : streams.first['code']!,
                      decoration: InputDecoration(
                        labelText: ctrl.tr('الشعبة', 'Filière', 'Stream'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      items: streams
                          .map((s) => DropdownMenuItem<String>(
                                value: s['code']!,
                                child: Text(ctrl.tr(s['ar']!, s['fr']!, s['en'])),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          p.streamCode = val;
                          ctrl.saveState();
                          setModalState(() {});
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF147A42),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(ctrl.tr('حفظ وإغلاق', 'Enregistrer', 'Save')),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _MainCategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget iconWidget;
  final VoidCallback onTap;

  const _MainCategoryCard({
    required this.title,
    required this.subtitle,
    required this.iconWidget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        decoration: BoxDecoration(
          color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : const Color(0xFFF9F9F4),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: (Theme.of(context).brightness == Brightness.dark)
                ? Colors.white12
                : const Color(0xFFE5E8E2),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              iconWidget,
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: (Theme.of(context).brightness == Brightness.dark) ? Colors.white : const Color(0xFF181C19),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 15.5,
                        color: (Theme.of(context).brightness == Brightness.dark) ? Colors.white70 : const Color(0xFF147A42),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Color(0xFF147A42),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.chevron_left,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeIllustration extends StatelessWidget {
  final String emoji;
  final Color bgColor;

  const _BadgeIllustration({required this.emoji, required this.bgColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        child: Text(emoji, style: const TextStyle(fontSize: 40)),
      ),
    );
  }
}

class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});

  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final results = ctrl.searchAllContent(_query);

    final q = _query.trim().toLowerCase();
    final matchedLevels = AppController.allLevels.where((l) {
      return q.isNotEmpty &&
          (l['code']!.toLowerCase().contains(q) ||
              l['ar']!.toLowerCase().contains(q) ||
              l['fr']!.toLowerCase().contains(q));
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(ctrl.tr('البحث السريع', 'Recherche rapide', 'Quick Search')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: ctrl.tr(
                  'ابحث عن ملف، مادة، أو سنة (مثال: 2025، رياضيات، 5AP)...',
                  'Rechercher un fichier, un niveau ou une année...',
                  'Search uploaded file, grade level, or year...',
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF147A42)),
                filled: true,
                fillColor: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF19241D) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: q.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        ctrl.tr(
                          'اكتب اسم المادة أو السنة للوصول السريع.',
                          'Tapez le nom du fichier ou du niveau.',
                          'Type a file name or level to search.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final lvl in matchedLevels)
                        Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFF147A42),
                              foregroundColor: Colors.white,
                              child: Icon(Icons.school),
                            ),
                            title: Text(ctrl.tr(lvl['ar']!, lvl['fr']!, lvl['en'])),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LevelSubjectsPage(levelCode: lvl['code']!),
                                ),
                              );
                            },
                          ),
                        ),
                      for (int i = 0; i < results.length; i++)
                        Card(
                          child: ListTile(
                            leading: Icon(
                              results[i]['type'] == 'pdf' ? Icons.picture_as_pdf : Icons.image,
                              color: const Color(0xFF147A42),
                              size: 30,
                            ),
                            title: Text(
                              ctrl.formatArabicFileTitle(results[i], i),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${results[i]['level']} • ${ctrl.subjectTitle(results[i]['subject']?.toString() ?? 'math')}',
                            ),
                            onTap: () {
                              final itemCopy = Map<String, dynamic>.from(results[i]);
                              itemCopy['title'] = ctrl.formatArabicFileTitle(results[i], i);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FileViewerPage(fileItem: itemCopy),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
