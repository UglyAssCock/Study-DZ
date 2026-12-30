import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../core/settings.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'calculator_page.dart';
import 'guide.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'more_page.dart';
import 'plan_page.dart';

/// The five main screens and the bar that switches between them.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _pages = <Widget>[HomePage(), LibraryPage(), PlanPage(), CalculatorPage(), MorePage()], _calculator = 3;

  /// A screen is built the first time it is opened, then kept as the student left it.
  final _built = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = App.read(context).settings;
      if (s.guide < Settings.currentGuide) showGuide(context);
    });
  }

  Future<void> _back(App app) async {
    if (app.tab.value != 0) {
      app.tab.value = 0;
      return;
    }
    if (app.settings.confirmExit) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(app.tr('الخروج من التطبيق؟', 'Quitter l\'application ?', 'Leave the app?')),
          content: Text(app.tr('ملفاتك وعلاماتك محفوظة.', 'Tes fichiers et tes notes sont enregistrés.', 'Your files and marks are saved.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.tr('البقاء', 'Rester', 'Stay'))),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(app.tr('خروج', 'Quitter', 'Leave'))),
          ],
        ),
      );
      if (leave != true) return;
    }
    await app.store.flush(); // the app is closed at once, even in the middle of a save
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = App.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: app.tab,
      builder: (context, tab, _) {
        _built.add(tab);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _back(app);
          },
          child: Scaffold(
            body: IndexedStack(
              index: tab,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  // The hidden pages stand still, and the "next" key of the keyboard does not go there.
                  TickerMode(enabled: i == tab, child: ExcludeFocus(excluding: i != tab, child: _built.contains(i) ? _pages[i] : const SizedBox.shrink())),
              ],
            ),
            // One banner for the five pages: it stays while the student goes from one to the other.
            bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
              const AdBanner(last: false),
              _NavBar(
                index: tab,
                onTap: (i) {
                  app.tab.value = i;
                  if (i == _calculator) app.ads.calculatorOpened();
                },
                items: [
                  (Icons.home_rounded, app.tr('سنتي', 'Mon année', 'My year'), Brand.green),
                  (Icons.local_library_rounded, app.tr('المكتبة', 'Biblio', 'Library'), const Color(0xFF2C5FE0)),
                  (Icons.event_available_rounded, app.tr('خطتي', 'Mon plan', 'My plan'), Brand.ember),
                  (Icons.calculate_rounded, app.tr('المعدل', 'Moyenne', 'Average'), const Color(0xFF7440D6)),
                  (Icons.person_rounded, app.tr('حسابي', 'Profil', 'Profile'), const Color(0xFFC92A6B)),
                ],
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap, required this.items});
  final int index;
  final ValueChanged<int> onTap;
  final List<(IconData, String, Color)> items;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: look.card, border: Border(top: BorderSide(color: look.line, width: 2))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(children: [
            for (final (i, (icon, label, color)) in items.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  label: label,
                  excludeSemantics: true,
                  child: InkResponse(
                    onTap: () {
                      if (i != index) HapticFeedback.selectionClick();
                      onTap(i);
                    },
                    radius: 40,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: easeOutStrong,
                        width: 58,
                        height: 34,
                        decoration: BoxDecoration(
                          color: i == index ? look.wash(color) : Colors.transparent,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: i == index ? look.onWash(color).withOpacity(.55) : Colors.transparent, width: 2),
                        ),
                        child: Icon(icon, size: 25, color: i == index ? look.onWash(color) : look.soft),
                      ),
                      const SizedBox(height: 2),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FitText(
                          label,
                          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.3,
                            fontWeight: i == index ? FontWeight.w800 : FontWeight.w500,
                            color: i == index ? look.onWash(color) : look.soft,
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
