import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app.dart';
import 'features/home_shell.dart';
import 'features/onboarding.dart';
import 'features/start_page.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    final licence = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Baloo Bhaijaan 2'], licence);
    // The same licence, under Google's copyright line.
    yield LicenseEntryWithLineBreaks(const ['Noto Color Emoji'], 'Copyright 2022 Google Inc.${licence.substring(licence.indexOf('\n'))}');
  });
  final app = await App.open();
  unawaited(app.ads.start(welcome: app.settings.onboarded));
  runApp(StudyDzApp(app));
  await start(app);
}

/// Work that must not delay the first screen.
Future<void> start(App app) async {
  final saved = File('${app.store.dir.path}/calendar.json');
  var ok = false;
  try {
    ok = await saved.exists() && app.calendar.use(await saved.readAsString());
  } catch (_) {}
  if (!ok) app.calendar.use(await rootBundle.loadString('assets/calendar.json'));
  app.library.onCalendar = app.calendar.use;

  await Future.wait([app.library.load(), app.downloads.load()]);
  unawaited(app.reminders.start());
  unawaited(app.library.refresh());
}

class StudyDzApp extends StatefulWidget {
  const StudyDzApp(this.app, {super.key});
  final App app;

  @override
  State<StudyDzApp> createState() => _StudyDzAppState();
}

class _StudyDzAppState extends State<StudyDzApp> with WidgetsBindingObserver {
  App get app => widget.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      app.ads.left();
      app.store.flush();
      app.reminders.schedule();
    } else if (state == AppLifecycleState.resumed) {
      app.streak.useFreezes();
      app.ads.returned(busy: app.reading > 0);
      app.progress.refresh(); // the day may have changed
      app.reminders.resumed();
    }
  }

  @override
  Widget build(BuildContext context) => AppScope(
        app: app,
        child: ListenableBuilder(
          listenable: Listenable.merge([app.settings, app.ads]),
          builder: (context, _) {
            final s = app.settings;
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Study DZ',
              themeMode: s.themeMode,
              theme: buildTheme(Look.light),
              darkTheme: buildTheme(Look.night),
              // The Algerian locale keeps 0-9 digits in Arabic.
              locale: s.lang == 'ar' ? const Locale('ar', 'DZ') : Locale(s.lang),
              supportedLocales: const [Locale('ar', 'DZ'), Locale('fr'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
                // For pages without a title bar. Without this the clock of the phone is white on a pale page.
                value: overlay(Look.of(context).dark),
                child: Keyboard(
                  open: MediaQuery.viewInsetsOf(context).bottom > 0,
                  child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: child!),
                ),
              ),
              home: s.onboarded
                  ? AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: app.ads.starting ? const StartPage() : const HomeShell())
                  : const OnboardingPage(),
            );
          },
        ),
      );
}
