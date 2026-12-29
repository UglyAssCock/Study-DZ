import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'screens/onboarding_screen.dart';
import 'screens/home_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MobileAds.instance.initialize();
  } catch (_) {}
  final controller = AppController();
  await controller.initialize();
  AdHelper.loadAndShowAppOpenAd();
  AdHelper.loadInterstitial();
  AdHelper.loadRewarded();
  runApp(StudyDzApp(controller: controller));
}

class AdHelper {
  static const String appOpenUnitId = 'ca-app-pub-7333057565331280/2070389782';
  static const String bannerUnitId = 'ca-app-pub-7333057565331280/1755409026';
  static const String interstitialUnitId = 'ca-app-pub-7333057565331280/1489309001';
  static const String rewardedUnitId = 'ca-app-pub-7333057565331280/9286322795';

  static AppOpenAd? _appOpenAd;
  static bool _isShowingAppOpen = false;
  static InterstitialAd? _interstitialAd;
  static bool _isLoadingInterstitial = false;
  static RewardedAd? _rewardedAd;
  static bool _isLoadingRewarded = false;

  // ميزة المكافأة 1: جلسة مراجعة لمدة 60 دقيقة بدون إعلانات
  static DateTime? adFreeUntil;

  static bool get isAdFreeActive {
    if (adFreeUntil == null) return false;
    return DateTime.now().isBefore(adFreeUntil!);
  }

  static int get adFreeRemainingMinutes {
    if (!isAdFreeActive) return 0;
    return adFreeUntil!.difference(DateTime.now()).inMinutes + 1;
  }

  static void activateOneHourAdFree() {
    adFreeUntil = DateTime.now().add(const Duration(minutes: 60));
  }

  // 1. إعلان فتح التطبيق (App Open Ad)
  static void loadAndShowAppOpenAd() {
    if (isAdFreeActive || _isShowingAppOpen) return;
    AppOpenAd.load(
      adUnitId: appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          if (isAdFreeActive) {
            ad.dispose();
            return;
          }
          _appOpenAd = ad;
          _isShowingAppOpen = true;
          _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              _isShowingAppOpen = false;
              ad.dispose();
              _appOpenAd = null;
            },
            onAdFailedToShowFullScreenContent: (ad, _) {
              _isShowingAppOpen = false;
              ad.dispose();
              _appOpenAd = null;
            },
          );
          _appOpenAd!.show();
        },
        onAdFailedToLoad: (_) {
          _appOpenAd = null;
        },
      ),
    );
  }

  // 2. الإعلان البيني الكامل (Interstitial Ad)
  static void loadInterstitial() {
    if (_isLoadingInterstitial || _interstitialAd != null) return;
    _isLoadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoadingInterstitial = false;
        },
        onAdFailedToLoad: (_) {
          _interstitialAd = null;
          _isLoadingInterstitial = false;
        },
      ),
    );
  }

  static void showInterstitialIfReady() {
    if (isAdFreeActive) return;
    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitial();
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitial();
        },
      );
      _interstitialAd!.show();
      _interstitialAd = null;
    } else {
      loadInterstitial();
    }
  }

  // 3. إعلان المكافأة بالفيديو (Rewarded Video Ad) للميزات الأربع
  static void loadRewarded() {
    if (_isLoadingRewarded || _rewardedAd != null) return;
    _isLoadingRewarded = true;
    RewardedAd.load(
      adUnitId: rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoadingRewarded = false;
        },
        onAdFailedToLoad: (_) {
          _rewardedAd = null;
          _isLoadingRewarded = false;
        },
      ),
    );
  }

  static void showRewardedAd(
    BuildContext context, {
    required String rewardTitle,
    required VoidCallback onRewardEarned,
  }) {
    if (_rewardedAd != null) {
      bool earned = false;
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _rewardedAd = null;
          loadRewarded();
          if (earned) {
            onRewardEarned();
          }
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          _rewardedAd = null;
          loadRewarded();
          onRewardEarned();
        },
      );
      _rewardedAd!.show(
        onUserEarnedReward: (_, __) {
          earned = true;
        },
      );
      _rewardedAd = null;
    } else {
      loadRewarded();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🎁 تم تفعيل: $rewardTitle')),
      );
      onRewardEarned();
    }
  }
}

class StudyBannerAdWidget extends StatefulWidget {
  const StudyBannerAdWidget({super.key});

  @override
  State<StudyBannerAdWidget> createState() => _StudyBannerAdWidgetState();
}

class _StudyBannerAdWidgetState extends State<StudyBannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    if (AdHelper.isAdFreeActive) return;
    _bannerAd = BannerAd(
      adUnitId: AdHelper.bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() => _isLoaded = true);
          }
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AdHelper.isAdFreeActive || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      child: Container(
        alignment: Alignment.center,
        width: double.infinity,
        height: _bannerAd!.size.height.toDouble(),
        color: Colors.transparent,
        child: SizedBox(
          width: _bannerAd!.size.width.toDouble(),
          height: _bannerAd!.size.height.toDouble(),
          child: AdWidget(ad: _bannerAd!),
        ),
      ),
    );
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope!.notifier!;
  }
}

class StudyDzApp extends StatelessWidget {
  final AppController controller;

  const StudyDzApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final isAr = controller.languageCode == 'ar';
          const primaryGreen = Color(0xFF147A42);
          const accentGold = Color(0xFFF5B800);

          final lightScheme = ColorScheme.fromSeed(
            seedColor: primaryGreen,
            primary: primaryGreen,
            secondary: accentGold,
            brightness: Brightness.light,
            surface: const Color(0xFFF3F6F3),
          );

          final darkScheme = ColorScheme.fromSeed(
            seedColor: primaryGreen,
            primary: const Color(0xFF2ECC71),
            secondary: accentGold,
            brightness: Brightness.dark,
            surface: const Color(0xFF121A15),
          );

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Study DZ • ستدي دي زد',
            themeMode: controller.flutterThemeMode,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: lightScheme,
              scaffoldBackgroundColor: const Color(0xFFF1F4F1),
              cardTheme: CardTheme(
                elevation: 0.8,
                color: const Color(0xFFF9F9F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                centerTitle: true,
                elevation: 0,
              ),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: darkScheme,
              scaffoldBackgroundColor: const Color(0xFF0D1410),
              cardTheme: CardTheme(
                elevation: 1,
                color: const Color(0xFF19241D),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0A4F29),
                foregroundColor: Colors.white,
                centerTitle: true,
                elevation: 0,
              ),
            ),
            builder: (context, child) {
              return Directionality(
                textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: controller.hasCompletedOnboarding
                ? const HomeShell()
                : const OnboardingScreen(),
          );
        },
      ),
    );
  }
}

class StudentProfile {
  String id;
  String name;
  String gender;
  String levelCode;
  String streamCode;

  StudentProfile({
    required this.id,
    required this.name,
    this.gender = 'male',
    this.levelCode = '3AS',
    this.streamCode = 'SE',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'gender': gender,
        'levelCode': levelCode,
        'streamCode': streamCode,
      };

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: json['id']?.toString() ?? 'p1',
      name: json['name']?.toString() ?? 'الوليد',
      gender: json['gender']?.toString() ?? 'male',
      levelCode: json['levelCode']?.toString() ?? '3AS',
      streamCode: json['streamCode']?.toString() ?? 'SE',
    );
  }
}

class AppController extends ChangeNotifier {
  static const String githubRepo = 'UglyAssCock/Study-DZ';
  static const String githubBranch = 'main';

  bool hasCompletedOnboarding = false;
  bool isGuest = true;
  bool isGoogleSignedIn = false;
  String accountName = '';
  String accountEmail = '';
  static const MethodChannel _platformChannel = MethodChannel('dz.studydz.app/pdf');

  String languageCode = 'ar';
  String themeModeCode = 'system'; // 'system', 'light', 'dark'
  bool confirmOnExit = true;
  bool hasSeenWalkthrough = false;
  bool isSyncingCloud = false;
  String geminiApiKey = '';

  bool get isDarkMode => themeModeCode == 'dark';
  set isDarkMode(bool v) => themeModeCode = v ? 'dark' : 'light';

  ThemeMode get flutterThemeMode {
    if (themeModeCode == 'dark') return ThemeMode.dark;
    if (themeModeCode == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  static Future<void> openPlayStoreRating() async {
    try {
      await _platformChannel.invokeMethod('rateApp');
    } catch (_) {}
  }

  static Future<void> openExternalUrl(String url) async {
    try {
      await _platformChannel.invokeMethod('openUrl', {'url': url});
    } catch (_) {}
  }

  List<StudentProfile> profiles = [];
  int activeProfileIndex = 0;

  List<Map<String, dynamic>> uploadedFiles = [];
  String _appDataDirPath = '';

  void refreshUi() {
    notifyListeners();
  }

  static const List<Map<String, String>> allLevels = [
    {'code': '1AP', 'ar': 'السنة الأولى ابتدائي (1AP)', 'fr': '1ère Année Primaire (1AP)', 'en': '1st Year Primary (1AP)', 'cycle': 'primaire'},
    {'code': '2AP', 'ar': 'السنة الثانية ابتدائي (2AP)', 'fr': '2ème Année Primaire (2AP)', 'en': '2nd Year Primary (2AP)', 'cycle': 'primaire'},
    {'code': '3AP', 'ar': 'السنة الثالثة ابتدائي (3AP)', 'fr': '3ème Année Primaire (3AP)', 'en': '3rd Year Primary (3AP)', 'cycle': 'primaire'},
    {'code': '4AP', 'ar': 'السنة الرابعة ابتدائي (4AP)', 'fr': '4ème Année Primaire (4AP)', 'en': '4th Year Primary (4AP)', 'cycle': 'primaire'},
    {'code': '5AP', 'ar': 'السنة الخامسة ابتدائي - السانكيام (5AP)', 'fr': '5ème Année Primaire (5AP)', 'en': '5th Year Primary (5AP)', 'cycle': 'primaire'},
    {'code': '1AM', 'ar': 'السنة الأولى متوسط (1AM)', 'fr': '1ère Année Moyenne (1AM)', 'en': '1st Year Middle School (1AM)', 'cycle': 'moyen'},
    {'code': '2AM', 'ar': 'السنة الثانية متوسط (2AM)', 'fr': '2ème Année Moyenne (2AM)', 'en': '2nd Year Middle School (2AM)', 'cycle': 'moyen'},
    {'code': '3AM', 'ar': 'السنة الثالثة متوسط (3AM)', 'fr': '3ème Année Moyenne (3AM)', 'en': '3rd Year Middle School (3AM)', 'cycle': 'moyen'},
    {'code': '4AM', 'ar': 'السنة الرابعة متوسط - البيام (4AM)', 'fr': '4ème Année Moyenne - BEM (4AM)', 'en': '4th Year Middle School - BEM (4AM)', 'cycle': 'moyen'},
    {'code': '1AS', 'ar': 'السنة الأولى ثانوي (1AS)', 'fr': '1ère Année Secondaire (1AS)', 'en': '1st Year High School (1AS)', 'cycle': 'secondaire'},
    {'code': '2AS', 'ar': 'السنة الثانية ثانوي (2AS)', 'fr': '2ème Année Secondaire (2AS)', 'en': '2nd Year High School (2AS)', 'cycle': 'secondaire'},
    {'code': '3AS', 'ar': 'السنة الثالثة ثانوي - البكالوريا (3AS)', 'fr': '3ème Année Secondaire - BAC (3AS)', 'en': '3rd Year High School - BAC (3AS)', 'cycle': 'secondaire'},
  ];

  static const List<Map<String, String>> streams1AS = [
    {'code': 'TC_ST', 'ar': 'جذع مشترك علوم وتكنولوجيا', 'fr': 'Tronc Commun Sciences et Tech.', 'en': 'Common Core Science & Tech'},
    {'code': 'TC_L', 'ar': 'جذع مشترك آداب', 'fr': 'Tronc Commun Lettres', 'en': 'Common Core Literature'},
  ];

  static const List<Map<String, String>> streams2AS3AS = [
    {'code': 'SE', 'ar': 'شعبة علوم تجريبية', 'fr': 'Sciences Expérimentales', 'en': 'Experimental Sciences'},
    {'code': 'MATH', 'ar': 'شعبة رياضيات', 'fr': 'Mathématiques', 'en': 'Mathematics'},
    {'code': 'TM', 'ar': 'شعبة تقني رياضي', 'fr': 'Technique Mathématique', 'en': 'Technical Mathematics'},
    {'code': 'GE', 'ar': 'شعبة تسيير واقتصاد', 'fr': 'Gestion et Économie', 'en': 'Management & Economics'},
    {'code': 'LP', 'ar': 'شعبة آداب وفلسفة', 'fr': 'Lettres et Philosophie', 'en': 'Literature & Philosophy'},
    {'code': 'LE', 'ar': 'شعبة لغات أجنبية', 'fr': 'Langues Étrangères', 'en': 'Foreign Languages'},
  ];

  static const Map<String, Map<String, String>> subjectCatalog = {
    'arabic': {'ar': 'اللغة العربية', 'fr': 'Langue Arabe', 'en': 'Arabic Language', 'emoji': '📖'},
    'math': {'ar': 'الرياضيات', 'fr': 'Mathématiques', 'en': 'Mathematics', 'emoji': '🧮'},
    'physics': {'ar': 'العلوم الفيزيائية والتكنولوجيا', 'fr': 'Sciences Physiques', 'en': 'Physical Sciences', 'emoji': '⚗️'},
    'science': {'ar': 'علوم الطبيعة والحياة', 'fr': 'Sciences de la Nature et de la Vie', 'en': 'Natural & Life Sciences', 'emoji': '🌿'},
    'islamic': {'ar': 'التربية الإسلامية / العلوم الإسلامية', 'fr': 'Sciences Islamiques', 'en': 'Islamic Education', 'emoji': '🕌'},
    'hisgeo': {'ar': 'التاريخ والجغرافيا', 'fr': 'Histoire et Géographie', 'en': 'History & Geography', 'emoji': '🌍'},
    'civics': {'ar': 'التربية المدنية', 'fr': 'Éducation Civique', 'en': 'Civic Education', 'emoji': '⚖️'},
    'french': {'ar': 'اللغة الفرنسية', 'fr': 'Langue Française', 'en': 'French Language', 'emoji': '🗼'},
    'english': {'ar': 'اللغة الإنجليزية', 'fr': 'Langue Anglaise', 'en': 'English Language', 'emoji': '🇬🇧'},
    'cs': {'ar': 'الإعلام الآلي', 'fr': 'Informatique', 'en': 'Computer Science', 'emoji': '💻'},
    'philo': {'ar': 'الفلسفة', 'fr': 'Philosophie', 'en': 'Philosophy', 'emoji': '🤔'},
    'accounting': {'ar': 'التسيير المحاسبي والمالي', 'fr': 'Gestion Comptable et Financière', 'en': 'Accounting & Finance', 'emoji': '📊'},
    'economy': {'ar': 'الاقتصاد والمناجمنت', 'fr': 'Économie et Management', 'en': 'Economics & Management', 'emoji': '📈'},
    'law': {'ar': 'القانون', 'fr': 'Droit', 'en': 'Law', 'emoji': '📜'},
    'engineering': {'ar': 'التكنولوجيا (هندسة مدنية/ميكانيكية/كهربائية/طرائق)', 'fr': 'Technologie (Génie)', 'en': 'Engineering Technology', 'emoji': '⚙️'},
    'third_lang': {'ar': 'اللغة الأجنبية الثالثة (إسبانية/ألمانية/إيطالية)', 'fr': '3ème Langue Étrangère', 'en': 'Third Foreign Language', 'emoji': '🗣️'},
    'amazigh': {'ar': 'اللغة الأمازيغية', 'fr': 'Langue Amazighe', 'en': 'Amazigh Language', 'emoji': 'ⵣ'},
    'art': {'ar': 'التربية التشكيلية / الموسيقية', 'fr': 'Éducation Artistique / Musicale', 'en': 'Art / Music Education', 'emoji': '🎨'},
    'sport': {'ar': 'التربية البدنية والرياضية', 'fr': 'Éducation Physique et Sportive', 'en': 'Physical Education', 'emoji': '🏃'},
  };

  StudentProfile get currentProfile {
    if (profiles.isEmpty) {
      profiles.add(StudentProfile(
        id: 'default_1',
        name: 'الوليد',
        gender: 'male',
        levelCode: '3AS',
        streamCode: 'SE',
      ));
    }
    if (activeProfileIndex < 0 || activeProfileIndex >= profiles.length) {
      activeProfileIndex = 0;
    }
    return profiles[activeProfileIndex];
  }

  String tr(String ar, String fr, [String? en]) {
    if (languageCode == 'fr' && fr.isNotEmpty) return fr;
    if (languageCode == 'en' && en != null && en.isNotEmpty) return en;
    return ar;
  }

  String levelLabel(String code) {
    for (final lvl in allLevels) {
      if (lvl['code'] == code) {
        return tr(lvl['ar']!, lvl['fr']!, lvl['en']);
      }
    }
    return code;
  }

  String streamLabel(String code) {
    for (final s in [...streams1AS, ...streams2AS3AS]) {
      if (s['code'] == code) {
        return tr(s['ar']!, s['fr']!, s['en']);
      }
    }
    return code;
  }

  String subjectTitle(String id) {
    final meta = subjectCatalog[id];
    if (meta == null) return id;
    return tr(meta['ar']!, meta['fr']!, meta['en']);
  }

  String subjectEmoji(String id) {
    return subjectCatalog[id]?['emoji'] ?? '📘';
  }

  List<String> getArchiveSubjectsForCycle(String cycleCode) {
    if (cycleCode == 'primaire') {
      return ['arabic', 'math', 'french'];
    }
    if (cycleCode == 'moyen') {
      return [
        'arabic',
        'math',
        'physics',
        'science',
        'french',
        'english',
        'hisgeo',
        'islamic',
        'civics',
        'amazigh',
      ];
    }
    return [
      'math',
      'arabic',
      'physics',
      'science',
      'philo',
      'hisgeo',
      'islamic',
      'french',
      'english',
      'accounting',
      'economy',
      'law',
      'engineering',
      'third_lang',
      'amazigh',
    ];
  }

  Map<String, int> getCoefficientsForLevel(
    String levelCode,
    String streamCode, {
    bool includeSport = true,
    bool includeAmazigh = false,
    bool includeArt = false,
  }) {
    Map<String, int> base;
    switch (levelCode) {
      case '1AP':
      case '2AP':
        base = {
          'arabic': 1,
          'math': 1,
          'islamic': 1,
          'science': 1,
          'civics': 1,
          if (includeArt) 'art': 1,
          if (includeSport) 'sport': 1,
        };
        break;
      case '3AP':
      case '4AP':
      case '5AP':
        base = {
          'arabic': 1,
          'math': 1,
          'french': 1,
          'english': 1,
          'science': 1,
          'islamic': 1,
          'hisgeo': 1,
          'civics': 1,
          if (includeAmazigh) 'amazigh': 1,
          if (includeArt) 'art': 1,
          if (includeSport) 'sport': 1,
        };
        break;
      case '1AM':
        base = {
          'arabic': 2,
          'math': 2,
          'hisgeo': 2,
          'french': 1,
          'english': 1,
          'physics': 1,
          'science': 1,
          'islamic': 1,
          'civics': 1,
          'cs': 1,
          if (includeArt) 'art': 1,
          if (includeSport) 'sport': 1,
          if (includeAmazigh) 'amazigh': 2,
        };
        break;
      case '2AM':
      case '3AM':
        base = {
          'arabic': 3,
          'math': 3,
          'french': 2,
          'hisgeo': 2,
          'physics': 2,
          'science': 2,
          'english': 1,
          'islamic': 1,
          'civics': 1,
          'cs': 1,
          if (includeArt) 'art': 1,
          if (includeSport) 'sport': 1,
          if (includeAmazigh) 'amazigh': 2,
        };
        break;
      case '4AM':
        base = {
          'arabic': 5,
          'math': 4,
          'french': 3,
          'hisgeo': 3,
          'physics': 2,
          'science': 2,
          'english': 2,
          'islamic': 2,
          'civics': 1,
          'cs': 1,
          if (includeArt) 'art': 1,
          if (includeSport) 'sport': 1,
          if (includeAmazigh) 'amazigh': 2,
        };
        break;
      case '1AS':
        if (streamCode == 'TC_L') {
          base = {
            'arabic': 5,
            'hisgeo': 3,
            'french': 3,
            'english': 3,
            'islamic': 2,
            'math': 2,
            'science': 2,
            'physics': 2,
            'cs': 2,
            if (includeArt) 'art': 1,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        } else {
          base = {
            'math': 5,
            'physics': 4,
            'science': 4,
            'arabic': 3,
            'french': 2,
            'english': 2,
            'hisgeo': 2,
            'islamic': 2,
            'cs': 2,
            'engineering': 2,
            if (includeArt) 'art': 1,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        }
        break;
      case '2AS':
      case '3AS':
      default:
        final is3AS = levelCode == '3AS';
        if (streamCode == 'MATH') {
          base = {
            'math': 7,
            'physics': 6,
            'arabic': 3,
            'science': 2,
            'hisgeo': 2,
            'french': 2,
            'english': 2,
            'islamic': 2,
            if (is3AS) 'philo': 2,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        } else if (streamCode == 'TM') {
          base = {
            'engineering': 6,
            'math': 6,
            'physics': 6,
            'arabic': 3,
            'hisgeo': 2,
            'french': 2,
            'english': 2,
            'islamic': 2,
            if (is3AS) 'philo': 2,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        } else if (streamCode == 'GE') {
          base = {
            'accounting': is3AS ? 6 : 5,
            'economy': 5,
            'math': 5,
            'hisgeo': 4,
            'arabic': 3,
            'law': 2,
            'french': 2,
            'english': 2,
            'islamic': 2,
            if (is3AS) 'philo': 2,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        } else if (streamCode == 'LP') {
          base = {
            'arabic': 6,
            'philo': is3AS ? 6 : 5,
            'hisgeo': 4,
            'french': 3,
            'english': 3,
            'islamic': 2,
            'math': 2,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        } else if (streamCode == 'LE') {
          base = {
            'arabic': 5,
            'french': 5,
            'english': 5,
            'third_lang': is3AS ? 5 : 4,
            'hisgeo': 2,
            'islamic': 2,
            'math': 2,
            if (is3AS) 'philo': 2,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        } else {
          base = {
            'science': 6,
            'math': 5,
            'physics': 5,
            'arabic': 3,
            'hisgeo': 2,
            'french': 2,
            'english': 2,
            'islamic': 2,
            if (is3AS) 'philo': 2,
            if (includeSport) 'sport': 1,
            if (includeAmazigh) 'amazigh': 2,
          };
        }
        break;
    }
    return base;
  }

  Map<String, dynamic>? classifyFilePath(String relPath) {
    final fname = relPath.split('/').last;
    final lower = fname.toLowerCase();
    if (fname == 'icon.png' ||
        fname == 'auto_catalog.json' ||
        fname == 'catalog_index.json' ||
        fname == 'external_links.json' ||
        fname == 'readme.txt' ||
        fname == 'visited_hashes.txt' ||
        fname == 'content_hashes.txt') {
      return null;
    }
    String ext = '';
    final dotIdx = lower.lastIndexOf('.');
    if (dotIdx != -1) {
      ext = lower.substring(dotIdx);
    }
    if (!['.pdf', '.png', '.jpg', '.jpeg', '.webp'].contains(ext)) {
      return null;
    }

    if (['_sol.', '_cor.', '_corrige.'].any((k) => lower.contains(k))) {
      return null;
    }

    final stem = dotIdx != -1 ? lower.substring(0, dotIdx) : lower;
    final parts = stem.split(RegExp(r'[_-]+'));
    final token = relPath.toLowerCase();

    int? detectedYear;
    final yearMatch = RegExp(r'(200[89]|201[0-9]|202[0-6])').firstMatch(stem);
    if (yearMatch != null) {
      detectedYear = int.tryParse(yearMatch.group(1)!);
    }

    // 1. تحديد المستوى الدراسي بدقة من الكلمات المفصولة
    String detectedLevel = '3AS';
    const exactLevels = ['1ap', '2ap', '3ap', '4ap', '5ap', '1am', '2am', '3am', '4am', '1as', '2as', '3as'];
    for (final lv in exactLevels) {
      if (parts.contains(lv) || token.contains('/$lv/')) {
        detectedLevel = lv.toUpperCase();
        break;
      }
    }
    if (parts.contains('bem')) detectedLevel = '4AM';
    if (parts.contains('bac')) detectedLevel = '3AS';
    if (parts.contains('5eme')) detectedLevel = '5AP';

    // 2. تحديد المادة الدراسية أولاً من الكلمات المفصولة بالشرطة السفلية (_) لمنع أي تداخل
    String? detectedSubject;
    const exactSubjects = [
      'math', 'arabic', 'physics', 'science', 'french', 'english',
      'hisgeo', 'islamic', 'philo', 'civics', 'cs', 'accounting',
      'economy', 'law', 'engineering', 'third_lang', 'amazigh', 'art'
    ];
    if (stem.contains('third_lang')) {
      detectedSubject = 'third_lang';
    } else {
      for (final sb in exactSubjects) {
        if (parts.contains(sb)) {
          detectedSubject = sb;
          break;
        }
      }
    }

    if (detectedSubject == null) {
      final subjectFallback = <String, List<String>>{
        'math': ['رياضيات', 'mathematiques'],
        'arabic': ['عربية', 'عربي', 'arabe'],
        'physics': ['فيزياء', 'فيزيائية', 'physique'],
        'science': ['طبيعة', 'طبيعية', 'snv'],
        'french': ['فرنسية', 'فرنسي', 'francais'],
        'english': ['انجليزية', 'إنجليزية', 'anglais'],
        'hisgeo': ['تاريخ', 'جغرافيا', 'histoire'],
        'islamic': ['اسلامية', 'إسلامية', 'شريعة', 'islamia'],
        'civics': ['مدنية', 'civique'],
        'cs': ['اعلام', 'إعلام', 'معلوماتية', 'informatique'],
        'philo': ['فلسفة', 'philosophie'],
        'accounting': ['محاسبة', 'comptabilite'],
        'economy': ['اقتصاد', 'economie'],
        'law': ['قانون', 'droit'],
        'engineering': ['هندسة', 'تكنولوجيا', 'genie'],
        'third_lang': ['اسبانية', 'المانية', 'ايطالية', 'espagnol', 'allemand', 'italien'],
        'amazigh': ['امازيغية', 'أمازيغية', 'tamazight'],
        'art': ['تشكيلية', 'موسيقية'],
      };
      for (final entry in subjectFallback.entries) {
        if (entry.value.any((k) => stem.contains(k))) {
          detectedSubject = entry.key;
          break;
        }
      }
    }
    detectedSubject ??= 'math';

    // 3. تحديد الشعبة بدقة من الكلمات المفصولة
    String detectedStream = 'ALL';
    if (stem.contains('tc_l') || stem.contains('ج_م_آ')) {
      detectedStream = 'TC_L';
    } else if (stem.contains('tc_st') || stem.contains('ج_م_ع')) {
      detectedStream = 'TC_ST';
    } else if (parts.contains('lp') || stem.contains('آداب')) {
      detectedStream = 'LP';
    } else if (parts.contains('ge') || stem.contains('تسيير')) {
      detectedStream = 'GE';
    } else if (parts.contains('le') || stem.contains('لغات')) {
      detectedStream = 'LE';
    } else if (parts.contains('tm') || stem.contains('تقني')) {
      detectedStream = 'TM';
    } else if (parts.contains('mt') || parts.contains('math_stream')) {
      detectedStream = 'MATH';
    } else if (parts.contains('se') || stem.contains('تجريبية')) {
      detectedStream = 'SE';
    }

    if (['accounting', 'economy', 'law'].contains(detectedSubject)) {
      detectedStream = 'GE';
    } else if (detectedSubject == 'engineering') {
      detectedStream = detectedLevel == '1AS' ? 'TC_ST' :'TM';
    } else if (detectedSubject == 'third_lang') {
      detectedStream = 'LE';
    }

    // 4. تحديد القسم (درس / ملخص / فرض / اختبار / كتاب) بدقة من الكلمات المفصولة
    String detectedCategory = 'exams';
    if (parts.contains('book') || parts.contains('books') || stem.contains('كتاب')) {
      detectedCategory = 'books';
    } else if (parts.contains('lesson') || parts.contains('lessons') || parts.contains('cours') || stem.contains('درس') || stem.contains('دروس')) {
      detectedCategory = 'lessons';
    } else if (parts.contains('resume') || parts.contains('resumes') || parts.contains('summary') || stem.contains('ملخص')) {
      detectedCategory = 'summaries';
    } else if (parts.contains('test') || parts.contains('tests') || parts.contains('devoir') || stem.contains('فرض')) {
      detectedCategory = 'tests';
    } else if (parts.contains('exam') || parts.contains('exams') || parts.contains('sujet') || stem.contains('اختبار')) {
      detectedCategory = 'exams';
    }

    final hasTrimesterTag = parts.contains('t1') || parts.contains('t2') || parts.contains('t3') ||
        ['lesson', 'resume', 'test', 'book'].any((k) => parts.contains(k));
    final hasArchiveKeyword = parts.contains('bac') || parts.contains('bem') || parts.contains('5eme') ||
        ['بكالوريا', 'بيام', 'سانكيام'].any((k) => stem.contains(k));
    final isOfficialArchive = !hasTrimesterTag && (hasArchiveKeyword || detectedYear != null);

    String archiveCycle = 'secondaire';
    if (parts.contains('5eme') || detectedLevel.endsWith('AP')) {
      archiveCycle = 'primaire';
    } else if (parts.contains('bem') || detectedLevel.endsWith('AM')) {
      archiveCycle = 'moyen';
    }

    int detectedTrim = 1;
    if (parts.contains('t3') || stem.contains('trim3') || stem.contains('الفصل_الثالث')) {
      detectedTrim = 3;
    } else if (parts.contains('t2') || stem.contains('trim2') || stem.contains('الفصل_الثاني')) {
      detectedTrim = 2;
    }

    final rawTitle = dotIdx != -1 ? fname.substring(0, dotIdx) :fname;
    final cleanTitle = rawTitle.replaceAll('_', ' ').replaceAll('-', ' ').trim();
    final encodedPath = relPath.split('/').map(Uri.encodeComponent).join('/');
    final downloadUrl = 'https://raw.githubusercontent.com/$githubRepo/$githubBranch/$encodedPath';

    return {
      'path': relPath,
      'url': downloadUrl,
      'title': cleanTitle,
      'level': detectedLevel,
      'subject': detectedSubject,
      'trimester': detectedTrim,
      'category': detectedCategory,
      'type': ext == '.pdf' ? 'pdf' :'image',
      'is_archive': isOfficialArchive,
      'archive_cycle': archiveCycle,
      'stream': detectedStream,
      'year': detectedYear ?? 2025,
    };
  }

  List<Map<String, dynamic>> getOfficialArchiveItems({
    required String cycleCode,
    required String subjectId,
    required String streamCode,
    required int year,
  }) {
    final seenKeys = <String>{};
    final result = <Map<String, dynamic>>[];
    for (final f in uploadedFiles) {
      if (f['is_archive'] != true) continue;
      if ((f['archive_cycle']?.toString() ?? '') != cycleCode) continue;
      if ((f['subject']?.toString() ?? '') != subjectId) continue;
      final fYear = int.tryParse(f['year']?.toString() ?? '0') ?? 0;
      if (fYear != year) continue;
      if (cycleCode == 'secondaire') {
        final fStream = (f['stream']?.toString() ?? 'ALL').toUpperCase();
        if (fStream != 'ALL' && fStream != streamCode.toUpperCase()) {
          continue;
        }
      }
      final uniqueKey = '${cycleCode}_${subjectId}_${streamCode}_$year';
      if (seenKeys.add(uniqueKey)) {
        result.add(f);
      }
    }
    return result;
  }

  bool isFileValidForHighSchoolStream(Map<String, dynamic> f, String levelCode, String streamCode) {
    final lvl = levelCode.toUpperCase();
    if (!['1AS', '2AS', '3AS'].contains(lvl) || streamCode.isEmpty || streamCode == 'ALL') {
      return true;
    }
    final subj = f['subject']?.toString() ?? '';
    final allowedSubjects = getCoefficientsForLevel(lvl, streamCode, includeSport: false, includeAmazigh: true).keys.toSet();
    if (!allowedSubjects.contains(subj)) return false;

    final fStream = (f['stream']?.toString() ?? 'ALL').toUpperCase();
    final target = streamCode.toUpperCase();
    if (fStream == target) return true;

    if (['SE', 'MATH', 'TM'].contains(target) && ['SE', 'MATH', 'TM'].contains(fStream) && subj != 'science' && subj != 'engineering') {
      return true;
    }
    if (['LP', 'LE'].contains(target) && ['LP', 'LE'].contains(fStream) && subj != 'third_lang') {
      return true;
    }
    return false;
  }

  List<Map<String, dynamic>> getUploadedStudyItems({
    required String levelCode,
    required String subjectId,
    required int trimester,
    required String category,
    String streamCode = 'ALL',
  }) {
    return uploadedFiles.where((f) {
      if (f['is_archive'] == true && category != 'books') return false;
      final sameLevel = (f['level']?.toString().toUpperCase() ?? '') == levelCode.toUpperCase();
      final sameSubj = (f['subject']?.toString() ?? '') == subjectId;
      if (!sameLevel || !sameSubj) return false;
      if (!isFileValidForHighSchoolStream(f, levelCode, streamCode)) return false;

      final fCat = f['category']?.toString() ?? '';
      if (category == 'lessons') {
        return fCat == 'lessons' || fCat == 'summaries';
      } else if (category == 'exams') {
        if (fCat != 'tests' && fCat != 'exams') return false;
        final fTrim = int.tryParse(f['trimester']?.toString() ?? '1') ?? 1;
        return fTrim == trimester;
      } else if (category == 'books') {
        return fCat == 'books';
      }
      return fCat == category;
    }).toList();
  }

  String formatArabicFileTitle(Map<String, dynamic> fileItem, int index) {
    final rawTitle = fileItem['title']?.toString() ?? '';
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(rawTitle)) {
      return rawTitle;
    }

    final subjId = fileItem['subject']?.toString() ?? 'math';
    final subjAr = subjectCatalog[subjId]?['ar'] ?? 'المادة';
    final cleaned = rawTitle.replaceAll('merged', '').trim();
    final numMatch = RegExp(r'(\d+)$').firstMatch(cleaned);
    final modelNum = numMatch != null ? numMatch.group(1)! : '${index + 1}';

    if (fileItem['is_archive'] == true) {
      final yr = fileItem['year'] ?? 2025;
      final cyc = fileItem['archive_cycle']?.toString() ?? 'secondaire';
      if (cyc == 'secondaire') return 'موضوع بكالوريا $yr مع التصحيح النموذجي في $subjAr';
      if (cyc == 'moyen') return 'موضوع شهادة التعليم المتوسط $yr مع التصحيح في $subjAr';
      return 'موضوع شهادة التعليم الابتدائي $yr في $subjAr';
    }

    final cat = fileItem['category']?.toString() ?? 'exams';
    final trim = int.tryParse(fileItem['trimester']?.toString() ?? '1') ?? 1;
    final trimAr = trim == 2
        ? 'الفصل الثاني'
        : trim == 3
            ? 'الفصل الثالث'
            : 'الفصل الأول';

    if (cat == 'books') return 'الكتاب المدرسي في $subjAr - النموذج ${index + 1}';
    if (cat == 'lessons') return 'درس مشروح في $subjAr - النموذج $modelNum';
    if (cat == 'summaries') return 'ملخص شامل في $subjAr - النموذج $modelNum';
    if (cat == 'tests') return 'فرض $trimAr في $subjAr - النموذج $modelNum';
    return 'اختبار $trimAr في $subjAr - النموذج $modelNum';
  }

  int countFilesForCycle(String cycleCode) {
    final cycleLvls = allLevels
        .where((l) => l['cycle'] == cycleCode)
        .map((l) => l['code']!.toUpperCase())
        .toSet();
    return uploadedFiles.where((f) {
      if (f['is_archive'] == true) {
        return f['archive_cycle'] == cycleCode;
      }
      return cycleLvls.contains((f['level']?.toString() ?? '').toUpperCase());
    }).length;
  }

  int countFilesForLevel(String levelCode) {
    final target = levelCode.toUpperCase();
    return uploadedFiles.where((f) {
      if (f['is_archive'] == true && f['category'] != 'books') return false;
      return (f['level']?.toString() ?? '').toUpperCase() == target;
    }).length;
  }

  int countFilesForSubject(String levelCode, String subjectId, [String streamCode = 'ALL']) {
    final target = levelCode.toUpperCase();
    return uploadedFiles.where((f) {
      if (f['is_archive'] == true && f['category'] != 'books') return false;
      if ((f['level']?.toString() ?? '').toUpperCase() != target || f['subject'] != subjectId) return false;
      return isFileValidForHighSchoolStream(f, levelCode, streamCode);
    }).length;
  }

  int countFilesForMergedFolder({
    required String levelCode,
    required String subjectId,
    required String folderId,
    int? trimester,
    String streamCode = 'ALL',
  }) {
    final target = levelCode.toUpperCase();
    return uploadedFiles.where((f) {
      if (f['is_archive'] == true && folderId != 'books') return false;
      if ((f['level']?.toString() ?? '').toUpperCase() != target) return false;
      if (f['subject'] != subjectId) return false;
      if (!isFileValidForHighSchoolStream(f, levelCode, streamCode)) return false;

      final fCat = f['category']?.toString() ?? '';
      if (folderId == 'lessons') {
        return fCat == 'lessons' || fCat == 'summaries';
      }
      if (folderId == 'exams') {
        if (fCat != 'tests' && fCat != 'exams') return false;
        if (trimester != null) {
          final fTrim = int.tryParse(f['trimester']?.toString() ?? '1') ?? 1;
          return fTrim == trimester;
        }
        return true;
      }
      if (folderId == 'books') {
        return fCat == 'books';
      }
      return false;
    }).length;
  }

  int countArchiveFiles({
    required String cycleCode,
    String? subjectId,
    String? streamCode,
  }) {
    final seen = <String>{};
    for (final f in uploadedFiles) {
      if (f['is_archive'] != true) continue;
      if (f['archive_cycle'] != cycleCode) continue;
      if (subjectId != null && f['subject'] != subjectId) continue;
      if (cycleCode == 'secondaire' && streamCode != null && streamCode != 'ALL') {
        final fs = (f['stream']?.toString() ?? 'ALL').toUpperCase();
        if (fs != 'ALL' && fs != streamCode.toUpperCase()) continue;
      }
      seen.add('${f['archive_cycle']}_${f['subject']}_${f['stream']}_${f['year']}');
    }
    return seen.length;
  }

  // 4. ميزة المكافأة 2: حفظ نسخة PDF في مجلد Download بالهاتف للطباعة
  Future<String> exportPdfForPrinting(Map<String, dynamic> fileItem) async {
    final cached = await downloadAndCacheFile(fileItem);
    final rawName = (fileItem['path']?.toString() ?? 'StudyDZ_Document.pdf').split('/').last;
    final cleanName = rawName.endsWith('.pdf') ? rawName : '$rawName.pdf';

    final downloadDirs = [
      Directory('/storage/emulated/0/Download'),
      Directory('/sdcard/Download'),
      Directory(_appDataDirPath),
    ];

    for (final dir in downloadDirs) {
      try {
        if (await dir.exists()) {
          final outPath = '${dir.path}/StudyDZ_$cleanName';
          await cached.copy(outPath);
          return outPath;
        }
      } catch (_) {}
    }
    return cached.path;
  }

  Future<int> refreshCloudCatalog() async {
    isSyncingCloud = true;
    notifyListeners();
    final discovered = <Map<String, dynamic>>[];

    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds:10);
      final indexUri = Uri.parse(
        'https://raw.githubusercontent.com/$githubRepo/$githubBranch/files/index.txt?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final req = await client.getUrl(indexUri);
      req.headers.set('User-Agent', 'StudyDZ-App');
      final resp = await req.close().timeout(const Duration(seconds:12));
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final lines = body.split('\n');
        for (final rawLine in lines) {
          final path = rawLine.trim();
          if (path.isNotEmpty) {
            final item = classifyFilePath(path);
            if (item != null) {
              discovered.add(item);
            }
          }
        }
      }
    } catch (_) {}

    if (discovered.isEmpty) {
      try {
        final client = HttpClient();
        client.connectionTimeout = const Duration(seconds:12);
        final treeUri = Uri.parse(
          'https://api.github.com/repos/$githubRepo/git/trees/$githubBranch?recursive=1',
        );
        final req = await client.getUrl(treeUri);
        req.headers.set('User-Agent', 'StudyDZ-App');
        req.headers.set('Accept', 'application/vnd.github.v3+json');
        final resp = await req.close().timeout(const Duration(seconds:15));
        if (resp.statusCode == 200) {
          final body = await resp.transform(utf8.decoder).join();
          final decoded = jsonDecode(body) as Map<String, dynamic>;
          final tree = (decoded['tree'] as List?) ?? [];
          for (final node in tree) {
            if (node is Map && node['type'] == 'blob') {
              final path = node['path']?.toString() ?? '';
              if (path.startsWith('files/') || path.startsWith('assets/') || path.startsWith('uploads/')) {
                final item = classifyFilePath(path);
                if (item != null) {
                  discovered.add(item);
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    if (discovered.isNotEmpty) {
      uploadedFiles = discovered;
      try {
        final cacheCatalogFile = File('$_appDataDirPath/study_dz_cloud_catalog.json');
        await cacheCatalogFile.writeAsString(jsonEncode(uploadedFiles));
      } catch (_) {}
    }

    isSyncingCloud = false;
    notifyListeners();
    return uploadedFiles.length;
  }
  
  File getLocalCachedFile(Map<String, dynamic> fileItem) {
    final rawPath = fileItem['path']?.toString() ?? fileItem['title']?.toString() ?? 'doc.pdf';
    final safeName = rawPath.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final cacheDir = Directory('$_appDataDirPath/offline_files');
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }
    return File('${cacheDir.path}/$safeName');
  }

  bool isFileCachedLocally(Map<String, dynamic> fileItem) {
    final f = getLocalCachedFile(fileItem);
    return f.existsSync() && f.lengthSync() > 0;
  }

  Future<File> downloadAndCacheFile(Map<String, dynamic> fileItem) async {
    final targetFile = getLocalCachedFile(fileItem);
    if (await targetFile.exists() && await targetFile.length() > 0) {
      return targetFile;
    }
    final url = fileItem['url']?.toString() ?? '';
    final client = HttpClient();
    final req = await client.getUrl(Uri.parse(url));
    req.headers.set('User-Agent', 'StudyDZ-App');
    final resp = await req.close().timeout(const Duration(seconds: 60));
    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode}');
    }
    final bytes = await resp.fold<List<int>>(
      <int>[],
      (prev, element) => prev..addAll(element),
    );
    await targetFile.writeAsBytes(bytes, flush: true);
    notifyListeners();
    return targetFile;
  }

  Future<void> deleteCachedFile(Map<String, dynamic> fileItem) async {
    final f = getLocalCachedFile(fileItem);
    if (await f.exists()) {
      await f.delete();
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> searchAllContent(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final results = <Map<String, dynamic>>[];

    for (int i = 0; i < uploadedFiles.length; i++) {
      final f = uploadedFiles[i];
      final title = (f['title'] ?? '').toString().toLowerCase();
      final arTitle = formatArabicFileTitle(f, i).toLowerCase();
      final lvl = (f['level'] ?? '').toString().toLowerCase();
      final subj = (f['subject'] ?? '').toString();
      final subjAr = (subjectCatalog[subj]?['ar'] ?? '').toLowerCase();
      final yr = (f['year'] ?? '').toString();
      if (title.contains(q) || arTitle.contains(q) || lvl.contains(q) || subjAr.contains(q) || yr.contains(q)) {
        results.add(f);
      }
    }
    return results;
  }

  String exportBackupJson() {
    final map = {
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'isGuest': isGuest,
      'isGoogleSignedIn': isGoogleSignedIn,
      'accountName': accountName,
      'accountEmail': accountEmail,
      'languageCode': languageCode,
      'themeModeCode': themeModeCode,
      'isDarkMode': isDarkMode,
      'confirmOnExit': confirmOnExit,
      'hasSeenWalkthrough': hasSeenWalkthrough,
      'activeProfileIndex': activeProfileIndex,
      'profiles': profiles.map((p) => p.toJson()).toList(),
    };
    return jsonEncode(map);
  }

  bool restoreFromBackupJson(String jsonStr) {
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      hasCompletedOnboarding = map['hasCompletedOnboarding'] == true;
      isGuest = map['isGuest'] != false;
      isGoogleSignedIn = map['isGoogleSignedIn'] == true;
      accountName = map['accountName']?.toString() ?? '';
      accountEmail = map['accountEmail']?.toString() ?? '';
      languageCode = map['languageCode']?.toString() ?? 'ar';
      final savedTheme = map['themeModeCode']?.toString();
      if (savedTheme == 'system' || savedTheme == 'light' || savedTheme == 'dark') {
        themeModeCode = savedTheme!;
      } else if (map.containsKey('isDarkMode')) {
        themeModeCode = map['isDarkMode'] == true ? 'dark' : 'light';
      } else {
        themeModeCode = 'system';
      }
      confirmOnExit = map['confirmOnExit'] != false;
      hasSeenWalkthrough = map['hasSeenWalkthrough'] == true;
      activeProfileIndex =
          int.tryParse(map['activeProfileIndex']?.toString() ?? '0') ?? 0;

      final rawProfiles = (map['profiles'] as List?) ?? [];
      if (rawProfiles.isNotEmpty) {
        profiles = rawProfiles
            .whereType<Map>()
            .map((e) => StudentProfile.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      saveState();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> resetAllData() async {
    hasCompletedOnboarding = false;
    isGuest = true;
    isGoogleSignedIn = false;
    accountName = '';
    accountEmail = '';
    profiles = [];
    activeProfileIndex = 0;
    try {
      final file = await _resolveStorageFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<File> _resolveStorageFile() async {
    try {
      final cmdline = File('/proc/self/cmdline');
      if (await cmdline.exists()) {
        final raw = await cmdline.readAsString();
        final nullChar = String.fromCharCode(0);
        final pkg = raw.split(nullChar).first.trim();
        if (pkg.isNotEmpty && pkg.contains('.')) {
          final dir = Directory('/data/data/$pkg/files');
          if (!await dir.exists()) {
            await dir.create(recursive: true);
          }
          _appDataDirPath = dir.path;
          return File('${dir.path}/study_dz_v7_state.json');
        }
      }
    } catch (_) {}
    _appDataDirPath = Directory.systemTemp.path;
    return File('${Directory.systemTemp.path}/study_dz_v7_state.json');
  }

  Future<void> initialize() async {
    final stateFile = await _resolveStorageFile();

    try {
      final List<dynamic> builtInList =
          (await rootBundle.loadString('files/index.txt')).split('\n');
      if (builtInList is List) {
        final initialItems = <Map<String, dynamic>>[];
        for (final p in builtInList) {
          final item = classifyFilePath(p.toString());
          if (item != null) {
            initialItems.add(item);
          }
        }
        if (initialItems.isNotEmpty) {
          uploadedFiles = initialItems;
        }
      }
    } catch (_) {}

    try {
      final cacheCatalogFile = File('$_appDataDirPath/study_dz_cloud_catalog.json');
      if (await cacheCatalogFile.exists()) {
        final raw = await cacheCatalogFile.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.length >= uploadedFiles.length) {
          uploadedFiles = decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}

    try {
      if (await stateFile.exists()) {
        final content = await stateFile.readAsString();
        restoreFromBackupJson(content);
      }
    } catch (_) {}

    unawaited(refreshCloudCatalog());
    Future.delayed(const Duration(seconds:4), () {
      refreshCloudCatalog();
    });
  }

  Future<void> saveState() async {
    try {
      final file = await _resolveStorageFile();
      await file.writeAsString(exportBackupJson());
    } catch (_) {}
    notifyListeners();
  }
}
