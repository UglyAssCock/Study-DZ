import 'package:flutter/material.dart';
import '../main.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AccountManagementPage();
  }
}

class AppDrawerMenu extends StatelessWidget {
  const AppDrawerMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final p = ctrl.currentProfile;
    final avatar = p.gender == 'female' ? '👧🏻' : '👦🏻';

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F6334), Color(0xFF147A42)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(avatar, style: const TextStyle(fontSize: 38)),
                ),
                const SizedBox(height: 12),
                Text(
                  p.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ctrl.isGoogleSignedIn
                      ? 'Google: ${ctrl.accountEmail}'
                      : ctrl.levelLabel(p.levelCode),
                  style: const TextStyle(color: Colors.white70, fontSize: 13.5),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline, color: Color(0xFF147A42)),
                  title: Text(
                    ctrl.tr('حسابي الشخصي', 'Mon Compte', 'My Account'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    ctrl.tr(
                      'الاسم، الجنس (ذكر/أنثى)، وحساب Google',
                      'Nom, sexe et connexion Google',
                      'Name, gender & Google Sign-In',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AccountManagementPage()),
                    );
                  },
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.language, color: Color(0xFF147A42)),
                          const SizedBox(width: 12),
                          Text(
                            ctrl.tr('اللغة / Language', 'Langue', 'Language'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'ar', label: Text('العربية')),
                          ButtonSegment(value: 'fr', label: Text('Français')),
                          ButtonSegment(value: 'en', label: Text('English')),
                        ],
                        selected: {ctrl.languageCode},
                        onSelectionChanged: (s) {
                          ctrl.languageCode = s.first;
                          ctrl.saveState();
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.brightness_6_outlined, color: Color(0xFF147A42)),
                          const SizedBox(width: 12),
                          Text(
                            ctrl.tr('المظهر / Theme', 'Apparence / Thème', 'App Theme'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: 'system',
                            label: Text(
                              ctrl.tr('تلقائي', 'Système', 'System'),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          ButtonSegment(
                            value: 'light',
                            label: Text(
                              ctrl.tr('فاتح', 'Clair', 'Light'),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          ButtonSegment(
                            value: 'dark',
                            label: Text(
                              ctrl.tr('داكن', 'Sombre', 'Dark'),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                        selected: {ctrl.themeModeCode},
                        onSelectionChanged: (s) {
                          final chosen = s.first;
                          ctrl.themeModeCode = chosen;
                          ctrl.saveState();
                          final label = chosen == 'system'
                              ? ctrl.tr('تلقائي (حسب النظام)', 'Système', 'System Default')
                              : chosen == 'dark'
                                  ? ctrl.tr('الوضع الداكن', 'Mode Sombre', 'Dark Mode')
                                  : ctrl.tr('الوضع الفاتح', 'Mode Clair', 'Light Mode');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(
                                ctrl.tr(
                                  'تم تغيير المظهر إلى: $label',
                                  'Thème changé : $label',
                                  'Theme changed to: $label',
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.exit_to_app_rounded, color: Color(0xFF147A42)),
                  title: Text(
                    ctrl.tr('تأكيد عند الخروج', 'Confirmer la sortie', 'Confirm on Exit'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                  subtitle: Text(
                    ctrl.tr(
                      'التنبيه عند الضغط على زر الرجوع',
                      'Demander avant de quitter',
                      'Ask before closing the app',
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: ctrl.confirmOnExit,
                  onChanged: (v) {
                    ctrl.confirmOnExit = v;
                    ctrl.saveState();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.explore_outlined, color: Color(0xFF147A42)),
                  title: Text(
                    ctrl.tr('دليل الاستخدام والمساعدة', 'Guide et Aide', 'App Walkthrough & Help'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    ctrl.tr(
                      'شرح سريع لجميع ميزات التطبيق',
                      'Découvrir les fonctionnalités',
                      'Quick tour of app features',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    showStudyWalkthrough(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.star_rate_rounded, color: Color(0xFFF5B800)),
                  title: Text(
                    ctrl.tr('تقييم التطبيق', 'Noter l\'application', 'Rate Your App'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    ctrl.tr(
                      'شاركنا رأيك على متجر Google Play',
                      'Donnez votre avis sur Google Play',
                      'Leave a review on Google Play',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    AppController.openPlayStoreRating();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: Color(0xFF147A42)),
                  title: Text(
                    ctrl.tr('من نحن والمصادر', 'À propos & Sources', 'About Us & Sources'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AboutUsPage()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF147A42)),
                  title: Text(
                    ctrl.tr('سياسة الخصوصية', 'Politique de confidentialité', 'Privacy Policy'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AccountManagementPage extends StatefulWidget {
  const AccountManagementPage({super.key});

  @override
  State<AccountManagementPage> createState() => _AccountManagementPageState();
}

class _AccountManagementPageState extends State<AccountManagementPage> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ctrl = AppScope.of(context);
    _nameCtrl.text = ctrl.currentProfile.name;
    _emailCtrl.text = ctrl.accountEmail.isEmpty
        ? 'walid.studydz@gmail.com'
        : ctrl.accountEmail;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final p = ctrl.currentProfile;

    return Scaffold(
      bottomNavigationBar: const StudyBannerAdWidget(),
      appBar: AppBar(
        title: Text(ctrl.tr('حسابي الشخصي', 'Mon Compte', 'My Account')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 42,
                      backgroundColor: const Color(0xFF147A42).withOpacity(0.14),
                      child: Text(
                        p.gender == 'female' ? '👧🏻' : '👦🏻',
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: ctrl.tr('الاسم', 'Prénom', 'Name'),
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ctrl.tr('الجنس:', 'Sexe :', 'Gender:'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Text('👦🏻 ${ctrl.tr("ذكر", "Garçon", "Male")}'),
                          selected: p.gender == 'male',
                          onSelected: (_) {
                            setState(() => p.gender = 'male');
                            ctrl.saveState();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ChoiceChip(
                          label: Text('👧🏻 ${ctrl.tr("أنثى", "Fille", "Female")}'),
                          selected: p.gender == 'female',
                          onSelected: (_) {
                            setState(() => p.gender = 'female');
                            ctrl.saveState();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF147A42),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      if (_nameCtrl.text.trim().isNotEmpty) {
                        p.name = _nameCtrl.text.trim();
                        ctrl.saveState();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ctrl.tr('تم حفظ معلومات الحساب بنجاح', 'Profil enregistré', 'Profile saved'),
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: Text(ctrl.tr('حفظ التعديلات', 'Enregistrer', 'Save Changes')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        child: Text('G', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ctrl.isGoogleSignedIn
                              ? ctrl.tr(
                                  'مرتبط بحساب Google: ${ctrl.accountEmail}',
                                  'Connecté avec Google : ${ctrl.accountEmail}',
                                  'Signed in with Google: ${ctrl.accountEmail}',
                                )
                              : ctrl.tr(
                                  'ربط أو تسجيل الدخول بحساب Google',
                                  'Se connecter avec Google',
                                  'Sign in with Google',
                                ),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: ctrl.tr('بريد حساب Google', 'Adresse Gmail', 'Google Email'),
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () {
                      ctrl.isGoogleSignedIn = true;
                      ctrl.isGuest = false;
                      ctrl.accountEmail = _emailCtrl.text.trim();
                      if (_nameCtrl.text.trim().isNotEmpty) {
                        p.name = _nameCtrl.text.trim();
                        ctrl.accountName = p.name;
                      }
                      ctrl.saveState();
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ctrl.tr(
                              'تم تسجيل الدخول بحساب Google بنجاح!',
                              'Connecté avec Google !',
                              'Signed in with Google successfully!',
                            ),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.login),
                    label: Text(
                      ctrl.tr(
                        'تسجيل الدخول باستخدام Google',
                        'Connexion Google',
                        'Sign in with Google',
                      ),
                    ),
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

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(ctrl.tr('من نحن', 'À propos de nous', 'About Us')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Study DZ • ستدي دي زد 🇩🇿',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF147A42),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ctrl.tr(
                      'منصة تعليمية جزائرية شاملة صُممت لمرافقة التلاميذ في جميع الأطوار التعليمية الثلاثة (الابتدائي، المتوسط، الثانوي) مع الدروس والملخصات، الفروض والاختبارات، الكتب المدرسية، ومواضيع الشهادات الرسمية من 2008 إلى 2026، بالإضافة إلى حاسبة المعدل المعتمدة.\n\n'
                      'إخلاء مسؤولية: هذا التطبيق مبادرة تعليمية مستقلة وغير تابع لوزارة التربية الوطنية أو الديوان الوطني للامتحانات والمسابقات (ONEC).',
                      'Study DZ est une application éducative algérienne couvrant le Primaire, le Moyen (BEM) et le Secondaire (BAC).',
                      'Study DZ is an Algerian educational platform covering Primary, Middle (BEM), and High School (BAC) levels.\n\n'
                      'Disclaimer: Study DZ is an independent educational application and does NOT represent or affiliate with the Algerian Ministry of National Education or any government entity.',
                    ),
                    style: const TextStyle(fontSize: 15.5, height: 1.7),
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    ctrl.tr(
                      'مصدر المعلومات والامتحانات الرسمية:',
                      'Source officielle des examens nationaux :',
                      'Official Source of Government Exam Info:',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF147A42),
                      side: const BorderSide(color: Color(0xFF147A42)),
                    ),
                    onPressed: () => AppController.openExternalUrl('https://www.education.gov.dz'),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('https://www.education.gov.dz'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF147A42),
                    ),
                    onPressed: () => AppController.openPlayStoreRating(),
                    icon: const Icon(Icons.star_rate_rounded, color: Color(0xFFF5B800)),
                    label: Text(
                      ctrl.tr('تقييم التطبيق على Google Play', 'Noter sur Google Play', 'Rate on Google Play'),
                    ),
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

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(ctrl.tr('سياسة الخصوصية', 'Politique de confidentialité', 'Privacy Policy')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ctrl.tr('سياسة الخصوصية وحماية البيانات', 'Protection des données', 'Data Privacy Policy'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF147A42),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ctrl.tr(
                      '1. التخزين المحلي الكامل: يتم حفظ جميع بياناتك وعلاماتك محلياً داخل ذاكرة هاتفك فقط.\n\n'
                      '2. الإعلانات: يستخدم التطبيق إعلانات Google AdMob لدعم استمرارية الخدمة مجاناً للتلاميذ.\n\n'
                      '3. عدم مشاركة البيانات الشخصية: لا نقوم ببيع أو مشاركة أي بيانات شخصية مع أي طرف ثالث.',
                      'Toutes vos préférences et notes sont enregistrées localement sur votre téléphone.',
                      'All profile settings and calculated marks are stored locally on your device.',
                    ),
                    style: const TextStyle(fontSize: 15.5, height: 1.7),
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

Future<void> showStudyWalkthrough(BuildContext context) async {
  final ctrl = AppScope.of(context);
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => const _StudyWalkthroughDialog(),
  );
  if (!ctrl.hasSeenWalkthrough) {
    ctrl.hasSeenWalkthrough = true;
    ctrl.saveState();
  }
}

class _StudyWalkthroughDialog extends StatefulWidget {
  const _StudyWalkthroughDialog();

  @override
  State<_StudyWalkthroughDialog> createState() => _StudyWalkthroughDialogState();
}

class _StudyWalkthroughDialogState extends State<_StudyWalkthroughDialog> {
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final slides = [
      {
        'emoji': '🎓',
        'title': ctrl.tr(
          'أرشيف شامل لجميع الأطوار',
          'Archives complètes pour tous les niveaux',
          'Complete Exam & Study Archives',
        ),
        'body': ctrl.tr(
          'تصفح الدروس، الملخصات، الفروض، والاختبارات للابتدائي والمتوسط والثانوي، بالإضافة إلى مواضيع البكالوريا والبيام الرسمية من 2008 إلى 2026.',
          'Accédez aux cours, résumés, devoirs, examens et sujets officiels du BAC et BEM de 2008 à 2026.',
          'Browse lessons, summaries, tests, and official BAC & BEM exam papers with corrections from 2008 to 2026.',
        ),
      },
      {
        'emoji': '📄',
        'title': ctrl.tr(
          'قارئ PDF ذكي يعمل بدون إنترنت',
          'Lecteur PDF hors-ligne intégré',
          'Offline Built-In PDF Reader',
        ),
        'body': ctrl.tr(
          'أي ملف تفتحه يُحفظ تلقائياً في هاتفك للمراجعة لاحقاً بدون إنترنت، مع التمرير العمودي السلس، الانتقال السريع لأي صفحة، وحفظ نسخة للطباعة.',
          'Chaque fichier ouvert est mis en cache automatiquement pour une lecture hors-ligne fluide avec saut de page rapide.',
          'Every opened PDF is cached locally for offline review with vertical scrolling, quick page jump, and print export.',
        ),
      },
      {
        'emoji': '🧮',
        'title': ctrl.tr(
          'حاسبة المعدل وخطة النجاح',
          'Calculateur de moyenne et objectif',
          'Grade Calculator & Study Plan',
        ),
        'body': ctrl.tr(
          'احسب معدلك الفصلي أو معدل شهادة BAC و BEM وفق المعاملات الجزائرية الرسمية، وتعرّف على النقاط اللازمة للنجاح في الفصول القادمة.',
          'Calculez vos moyennes trimestrielles ou officielles (BAC / BEM) selon les coefficients algériens.',
          'Calculate trimester or official BAC/BEM averages with Algerian coefficients and plan target scores.',
        ),
      },
      {
        'emoji': '⚙️',
        'title': ctrl.tr(
          'تخصيص المظهر والتحكم السهل',
          'Thème système et contrôle facile',
          'System Theme & Easy Settings',
        ),
        'body': ctrl.tr(
          'افتح القائمة الجانبية (☰) لاختيار المظهر التلقائي حسب النظام أو الفاتح أو الداكن، تغيير اللغة، تقييم التطبيق، أو إعادة فتح هذا الدليل في أي وقت.',
          'Ouvrez le menu (☰) pour choisir le thème (Système, Clair, Sombre), changer la langue ou noter l\'application.',
          'Open the side menu (☰) anytime to switch between System, Light, and Dark themes, change language, or rate Study DZ.',
        ),
      },
    ];

    final isLast = _currentPage == slides.length - 1;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ctrl.tr('دليل Study DZ', 'Guide Study DZ', 'Study DZ Guide'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Color(0xFF147A42),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(ctrl.tr('تخطي', 'Passer', 'Skip')),
                ),
              ],
            ),
            SizedBox(
              height: 245,
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: slides.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (ctx, idx) {
                  final s = slides[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            color: const Color(0xFF147A42).withOpacity(isDark ? 0.25 : 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(s['emoji']!, style: const TextStyle(fontSize: 38)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          s['title']!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s['body']!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(slides.length, (i) {
                final active = i == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF147A42) : Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_currentPage > 0)
                  TextButton(
                    onPressed: () {
                      _pageCtrl.previousPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      );
                    },
                    child: Text(ctrl.tr('السابق', 'Précédent', 'Back')),
                  )
                else
                  const SizedBox(width: 64),
                const Spacer(),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF147A42),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    if (isLast) {
                      Navigator.of(context).pop();
                    } else {
                      _pageCtrl.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      );
                    }
                  },
                  icon: Icon(isLast ? Icons.check_rounded : Icons.arrow_forward_rounded, size: 18),
                  label: Text(
                    isLast
                        ? ctrl.tr('ابدأ الآن', 'Commencer', 'Get Started')
                        : ctrl.tr('التالي', 'Suivant', 'Next'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
