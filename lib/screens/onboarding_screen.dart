import 'package:flutter/material.dart';
import '../main.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameCtrl = TextEditingController(text: 'الوليد');
  String _selectedGender = 'male';
  String _selectedLevel = '3AS';
  String _selectedStream = 'SE';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _finishSetup(AppController ctrl, {bool googleSignIn = false, String? googleEmail, String? googleName}) {
    final finalName = (googleName != null && googleName.trim().isNotEmpty)
        ? googleName.trim()
        : (_nameCtrl.text.trim().isEmpty ? 'الوليد' : _nameCtrl.text.trim());

    ctrl.isGoogleSignedIn = googleSignIn;
    ctrl.isGuest = !googleSignIn;
    if (googleSignIn) {
      ctrl.accountName = finalName;
      ctrl.accountEmail = googleEmail ?? 'student.dz@gmail.com';
    }

    final profile = StudentProfile(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      name: finalName,
      gender: _selectedGender,
      levelCode: _selectedLevel,
      streamCode: _selectedStream,
    );

    ctrl.profiles = [profile];
    ctrl.activeProfileIndex = 0;
    ctrl.hasCompletedOnboarding = true;
    ctrl.saveState();
  }

  void _promptGoogleSignIn(BuildContext context, AppController ctrl) {
    final gNameCtrl = TextEditingController(text: _nameCtrl.text);
    final gEmailCtrl = TextEditingController(text: 'walid.studydz@gmail.com');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: const Text('G', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.red, fontSize: 20)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                ctrl.tr('تسجيل الدخول بحساب Google', 'Connexion avec Google', 'Sign in with Google'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: gNameCtrl,
              decoration: InputDecoration(
                labelText: ctrl.tr('الاسم الكامل', 'Nom complet', 'Full Name'),
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: gEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: ctrl.tr('بريد Gmail الإلكتروني', 'Adresse Gmail', 'Gmail Address'),
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctrl.tr('إلغاء', 'Annuler', 'Cancel')),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF147A42)),
            onPressed: () {
              Navigator.pop(ctx);
              _finishSetup(
                ctrl,
                googleSignIn: true,
                googleName: gNameCtrl.text,
                googleEmail: gEmailCtrl.text,
              );
            },
            icon: const Icon(Icons.check),
            label: Text(ctrl.tr('متابعة بحساب Google', 'Continuer', 'Continue')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AppScope.of(context);
    final is1AS = _selectedLevel == '1AS';
    final is2AS3AS = _selectedLevel == '2AS' || _selectedLevel == '3AS';
    final streams = is1AS ? AppController.streams1AS : AppController.streams2AS3AS;
    if ((is1AS || is2AS3AS) && !streams.any((s) => s['code'] == _selectedStream)) {
      _selectedStream = streams.first['code']!;
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D5E31), Color(0xFF147A42), Color(0xFF1B9452)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SegmentedButton<String>(
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return const Color(0xFFF5B800);
                          }
                          return Colors.white.withOpacity(0.15);
                        }),
                        foregroundColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return Colors.black87;
                          }
                          return Colors.white;
                        }),
                      ),
                      segments: const [
                        ButtonSegment(value: 'ar', label: Text('عربي')),
                        ButtonSegment(value: 'fr', label: Text('FR')),
                        ButtonSegment(value: 'en', label: Text('EN')),
                      ],
                      selected: {ctrl.languageCode},
                      onSelectionChanged: (s) {
                        ctrl.languageCode = s.first;
                        ctrl.saveState();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
                    children: [
                      TextSpan(text: 'Study ', style: TextStyle(color: Colors.white)),
                      TextSpan(text: 'DZ', style: TextStyle(color: Color(0xFFF5B800))),
                      TextSpan(text: ' • ستدي دي زد', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ctrl.tr(
                    'بوابتك التعليمية الشاملة للابتدائي والمتوسط والثانوي في الجزائر',
                    'Votre portail éducatif complet en Algérie',
                    'Your complete educational portal in Algeria',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _nameCtrl,
                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          labelText: ctrl.tr('اسم التلميذ(ة)', 'Prénom', 'Student Name'),
                          prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF147A42)),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ctrl.tr('اختر الجنس:', 'Choisissez le sexe :', 'Select Gender:'),
                        style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setState(() => _selectedGender = 'male'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _selectedGender == 'male'
                                      ? const Color(0xFFE8F5E9)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _selectedGender == 'male'
                                        ? const Color(0xFF147A42)
                                        : Colors.grey.shade300,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const Text('👦🏻', style: TextStyle(fontSize: 30)),
                                    const SizedBox(height: 4),
                                    Text(
                                      ctrl.tr('ذكر', 'Garçon', 'Male'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setState(() => _selectedGender = 'female'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _selectedGender == 'female'
                                      ? const Color(0xFFFCE4EC)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _selectedGender == 'female'
                                        ? Colors.pink.shade400
                                        : Colors.grey.shade300,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const Text('👧🏻', style: TextStyle(fontSize: 30)),
                                    const SizedBox(height: 4),
                                    Text(
                                      ctrl.tr('أنثى', 'Fille', 'Female'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedLevel,
                        decoration: InputDecoration(
                          labelText: ctrl.tr('السنة الدراسية', 'Niveau scolaire', 'Grade Level'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: AppController.allLevels
                            .map((lvl) => DropdownMenuItem<String>(
                                  value: lvl['code']!,
                                  child: Text(ctrl.tr(lvl['ar']!, lvl['fr']!, lvl['en'])),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedLevel = val);
                        },
                      ),
                      if (is1AS || is2AS3AS) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedStream,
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
                            if (val != null) setState(() => _selectedStream = val);
                          },
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF147A42),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _finishSetup(ctrl, googleSignIn: false),
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(
                          ctrl.tr('الدخول المباشر إلى التطبيق', 'Accéder à Study DZ', 'Continue to App'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black87,
                          side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _promptGoogleSignIn(context, ctrl),
                        icon: const Text(
                          'G',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.red,
                          ),
                        ),
                        label: Text(
                          ctrl.tr(
                            'تسجيل الدخول باستخدام Google',
                            'Se connecter avec Google',
                            'Sign in with Google',
                          ),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
