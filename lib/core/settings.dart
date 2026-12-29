import 'package:flutter/material.dart';

import '../data/curriculum.dart';
import 'store.dart';

/// The student's profile and choices. The keys are those of the first versions, so nobody has to set
/// up the app again after an update.
class Settings extends ChangeNotifier {
  Settings(this._store) {
    final m = _store.data;
    onboarded = m['hasCompletedOnboarding'] == true;
    wasOnboarded = onboarded;
    final l = '${m['languageCode']}';
    lang = const {'ar', 'fr', 'en'}.contains(l) ? l : 'ar';
    final t = '${m['themeModeCode']}';
    theme = const {'system', 'light', 'dark'}.contains(t)
        ? t
        : m['isDarkMode'] == true
            ? 'dark'
            : 'system';
    confirmExit = m['confirmOnExit'] != false;
    guide = m['guide'] as int? ?? 0;
    final profiles = m['profiles'];
    if (profiles is List && profiles.isNotEmpty) {
      final i = m['activeProfileIndex'];
      final p = profiles[i is int && i >= 0 && i < profiles.length ? i : 0];
      if (p is Map) {
        name = '${p['name'] ?? ''}'.trim();
        girl = p['gender'] == 'female';
        level = levelOf('${p['levelCode']}').code;
        stream = validStream(level, '${p['streamCode']}');
      }
    }
    // Every student used to start with this name. It is removed once; whoever is really called that can
    // type it again.
    if (m['nameChecked'] != true && name == 'الوليد') name = '';

    _store
      ..register('hasCompletedOnboarding', () => onboarded)
      ..register('languageCode', () => lang)
      ..register('themeModeCode', () => theme)
      ..register('confirmOnExit', () => confirmExit)
      ..register('guide', () => guide)
      ..register('nameChecked', () => true)
      ..register('activeProfileIndex', () => 0)
      ..register('profiles', () => [
            {'id': 'p1', 'name': name, 'gender': girl ? 'female' : 'male', 'levelCode': level, 'streamCode': stream},
          ]);
  }

  /// Raise this number to show the guide once more to everybody.
  static const currentGuide = 2;

  final Store _store;
  late bool onboarded, confirmExit;

  /// The profile existed when the app started, so this is not a new student.
  late final bool wasOnboarded;
  late String lang, theme;
  late int guide;
  String name = '', level = '3AS', stream = 'SE';
  bool girl = false;

  ThemeMode get themeMode => switch (theme) { 'dark' => ThemeMode.dark, 'light' => ThemeMode.light, _ => ThemeMode.system };

  String tr(String ar, String fr, String en) => lang == 'fr' ? fr : lang == 'en' ? en : ar;

  void update(void Function(Settings s) change) {
    change(this);
    stream = validStream(level, stream);
    _store.save();
    notifyListeners();
  }
}
