import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/app_info.dart';
import '../core/native.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

Future<void> openLink(BuildContext context, String url) async {
  if (!await Native.openUrl(url) && context.mounted) {
    toast(context, App.read(context).tr('تعذّر فتح الرابط', 'Impossible d\'ouvrir le lien', 'The link could not be opened'));
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context);
    const text = TextStyle(fontSize: 15.5, height: 1.7, fontWeight: FontWeight.w500);
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('من نحن', 'À propos', 'About'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
        const Center(child: Fennec(size: 120, cap: true)),
        const SizedBox(height: 10),
        const Text('Study DZ', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, height: 1.3, fontWeight: FontWeight.w800)),
        Text(app.tr('الإصدار $appVersion', 'Version $appVersion', 'Version $appVersion'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: look.soft)),
        const SizedBox(height: 18),
        Text(
          app.tr(
            'تطبيق جزائري يرافق التلاميذ في الابتدائي والمتوسط والثانوي: دروس وملخصات، فروض واختبارات، كتب مدرسية، مواضيع الشهادات الرسمية منذ 2008، خطة مراجعة وحاسبة معدل.',
            'Une application algérienne pour les élèves du primaire, du moyen et du secondaire : cours et résumés, devoirs et compositions, manuels, sujets officiels depuis 2008, plan de révision et calcul de moyenne.',
            'An Algerian app for primary, middle and high school students: lessons and summaries, tests and exams, textbooks, official papers since 2008, a study plan and an average calculator.',
          ),
          style: text,
        ),
        const SizedBox(height: 16),
        Pop(
          color: look.wash(Brand.gold),
          edge: Brand.gold,
          child: Text(
            app.tr(
              'إخلاء مسؤولية: هذا التطبيق مبادرة تعليمية مستقلة، وهو غير تابع لوزارة التربية الوطنية ولا للديوان الوطني للامتحانات والمسابقات (ONEC) ولا لأي جهة حكومية.',
              'Avertissement : cette application est une initiative éducative indépendante. Elle n\'est pas affiliée au ministère de l\'Éducation nationale, à l\'ONEC ni à aucun organisme public.',
              'Disclaimer: this is an independent educational app. It does not represent and is not affiliated with the Algerian Ministry of National Education, ONEC or any government entity.',
            ),
            style: text.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 18),
        Text(app.tr('المصدر الرسمي لمعلومات الامتحانات:', 'Source officielle des informations sur les examens :', 'Official source of exam information:'),
            style: const TextStyle(fontSize: 15.5, height: 1.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        PopButton('www.education.gov.dz', icon: Icons.open_in_new_rounded, color: look.card, textColor: look.ink, onTap: () => openLink(context, ministryUrl)),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => showLicensePage(context: context, applicationName: 'Study DZ', applicationVersion: appVersion),
          child: Text(app.tr('تراخيص البرمجيات والخطوط', 'Licences des logiciels et polices', 'Software and font licences')),
        ),
      ]),
    );
  }
}

/// What the app stores and what others receive. Keep it in step with the app and with the "Data safety"
/// form on Google Play.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context);
    final parts = <(IconData, String, String)>[
      (
        Icons.smartphone_rounded,
        app.tr('ما يبقى في هاتفك', 'Ce qui reste sur ton téléphone', 'What stays on your phone'),
        app.tr(
          'اسمك (إن كتبته)، سنتك وشعبتك، علاماتك، خطتك، سلسلة أيامك، المفضلة والملفات المحمّلة. لا يوجد حساب ولا تسجيل دخول، ولا نملك خادماً تُرسل إليه هذه المعلومات.',
          'Ton nom (si tu l\'écris), ton année et ta filière, tes notes, ton plan, ta série, tes favoris et les fichiers téléchargés. Il n\'y a ni compte ni connexion, et nous n\'avons aucun serveur qui reçoit ces informations.',
          'Your name (if you type it), year and stream, marks, plan, streak, favourites and downloaded files. There is no account or sign-in, and we have no server that receives this information.',
        ),
      ),
      (
        Icons.cloud_outlined,
        app.tr('النسخ الاحتياطي لأندرويد', 'Sauvegarde Android', 'Android backup'),
        app.tr(
          'إذا كان النسخ الاحتياطي مفعّلاً في هاتفك، يحفظ أندرويد نسخة من هذه المعلومات في حساب Google الخاص بك لاسترجاعها عند تغيير الهاتف. يمكنك إيقافه من إعدادات الهاتف.',
          'Si la sauvegarde est activée sur ton téléphone, Android garde une copie de ces informations dans ton compte Google pour les restaurer sur un nouveau téléphone. Tu peux la désactiver dans les réglages.',
          'If backup is on in your phone, Android keeps a copy of this information in your Google account to restore it on a new phone. You can turn it off in the phone settings.',
        ),
      ),
      (
        Icons.download_rounded,
        app.tr('تحميل الملفات', 'Téléchargement des fichiers', 'Downloading files'),
        app.tr(
          'الملفات محفوظة على GitHub. عند فتح ملف، تستقبل GitHub عنوان الإنترنت (IP) لهاتفك مثل أي موقع تزوره.',
          'Les fichiers sont hébergés par GitHub. Quand tu ouvres un fichier, GitHub reçoit l\'adresse IP de ton téléphone, comme n\'importe quel site.',
          'The files are hosted by GitHub. When you open one, GitHub receives your phone\'s IP address, as any website does.',
        ),
      ),
      (
        Icons.campaign_rounded,
        app.tr('الإعلانات', 'Publicités', 'Ads'),
        app.tr(
          'التطبيق مجاني بفضل إعلانات Google AdMob. قد تجمع Google معلومات عن الجهاز مثل عنوان IP ومعرّفات الجهاز والتفاعل مع الإعلانات. كل الإعلانات محددة بفئة «مناسب للجميع». في الابتدائي والمتوسط نطلب من Google معاملة المستعمل كطفل، بدون إعلانات مخصصة حسب الاهتمامات. وفي الثانوي تظهر استمارة الموافقة حيث يفرضها القانون.',
          'L\'application est gratuite grâce à Google AdMob. Google peut collecter des informations sur l\'appareil : adresse IP, identifiants de l\'appareil et interactions avec les publicités. Toutes les publicités sont limitées à la catégorie « tout public ». Pour le primaire et le moyen, nous demandons à Google de traiter l\'utilisateur comme un enfant, sans publicité personnalisée. Au lycée, un formulaire de consentement s\'affiche là où la loi l\'exige.',
          'The app is free thanks to Google AdMob. Google may collect device information such as the IP address, device identifiers and interactions with ads. All ads are limited to the "general audiences" rating. For primary and middle school we ask Google to treat the user as a child, without personalised ads. In high school a consent form appears where the law requires it.',
        ),
      ),
      (
        Icons.lock_open_rounded,
        app.tr('الأذونات', 'Autorisations', 'Permissions'),
        app.tr(
          'الإشعارات للتذكير بالمراجعة، وهي اختيارية. وعلى أندرويد 9 وما قبله، إذن التخزين لحفظ نسخة للطباعة في مجلد Download.',
          'Les notifications, facultatives, pour les rappels. Sur Android 9 et avant, l\'accès au stockage pour copier un fichier dans le dossier Download.',
          'Notifications, optional, for study reminders. On Android 9 and older, storage access to save a copy to print in the Download folder.',
        ),
      ),
      (
        Icons.delete_outline_rounded,
        app.tr('حذف معلوماتك', 'Supprimer tes données', 'Deleting your data'),
        app.tr(
          'امسح بيانات التطبيق من إعدادات الهاتف أو احذف التطبيق، فتُحذف كل المعلومات المحفوظة فيه.',
          'Efface les données de l\'application dans les réglages du téléphone ou désinstalle-la : tout ce qu\'elle contient est supprimé.',
          'Clear the app\'s data in the phone settings or uninstall it, and everything stored in it is deleted.',
        ),
      ),
      (
        Icons.mail_outline_rounded,
        app.tr('للتواصل', 'Contact', 'Contact'),
        app.tr('راسلنا عبر صفحتنا على فيسبوك.', 'Écris-nous sur notre page Facebook.', 'Write to us on our Facebook page.'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('سياسة الخصوصية', 'Confidentialité', 'Privacy policy'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
        for (final (icon, title, body) in parts)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 26, color: look.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(body, style: const TextStyle(fontSize: 15, height: 1.65, fontWeight: FontWeight.w500)),
                ]),
              ),
            ]),
          ),
        PopButton(
          app.tr('كيف تستعمل Google المعلومات', 'Comment Google utilise les données', 'How Google uses information'),
          icon: Icons.open_in_new_rounded,
          color: look.card,
          textColor: look.ink,
          small: true,
          onTap: () => openLink(context, 'https://policies.google.com/technologies/partner-sites'),
        ),
      ]),
    );
  }
}
