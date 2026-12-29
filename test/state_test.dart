import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app_info.dart';
import 'package:study_dz/core/settings.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/progress.dart';

import 'support.dart';

/// What the first versions of the app wrote on the phone.
Map<String, dynamic> oldState({String name = 'الوليد', String theme = 'dark', String level = '4AM', String stream = 'SE'}) => {
      'hasCompletedOnboarding': true,
      'isGuest': false,
      'isGoogleSignedIn': true,
      'accountName': 'Walid',
      'accountEmail': 'student.dz@gmail.com',
      'languageCode': 'fr',
      'themeModeCode': theme,
      'isDarkMode': true,
      'confirmOnExit': false,
      'hasSeenWalkthrough': true,
      'activeProfileIndex': 1,
      'profiles': [
        {'id': 'p1', 'name': 'Someone', 'gender': 'male', 'levelCode': '1AS', 'streamCode': 'TC_L'},
        {'id': 'p2', 'name': name, 'gender': 'female', 'levelCode': level, 'streamCode': stream},
      ],
    };

void main() {
  File fileIn(Directory d) => File('${d.path}/${Store.fileName}');

  group('Store', () {
    test('keeps what was saved, also the parts nobody asked for', () async {
      final dir = tempDir();
      fileIn(dir).writeAsStringSync('{"unknown":{"a":1},"mine":1}');
      final s = Store(dir)..register('mine', () => [1, 2]);
      await s.flush();
      expect(jsonDecode(fileIn(dir).readAsStringSync()), {
        'unknown': {'a': 1},
        'mine': [1, 2],
      });
      expect(fileIn(dir).parent.listSync().where((f) => f.path.endsWith('.tmp')), isEmpty);
    });

    test('a damaged file falls back on the previous copy, then on nothing', () async {
      final dir = tempDir();
      final s = Store(dir);
      var n = 1;
      s.register('n', () => n);
      await s.flush();
      n = 2;
      await s.flush();
      fileIn(dir).writeAsStringSync('{"n":2,"cut');
      expect(Store(dir).data['n'], 1);
      File('${fileIn(dir).path}.bak').writeAsStringSync('');
      expect(Store(dir).data, isEmpty);
    });
  });

  group('Update from the first versions', () {
    test('the profile stays, the fake sign-in and the default name go', () async {
      final dir = tempDir();
      fileIn(dir).writeAsStringSync(jsonEncode(oldState()));
      final store = Store(dir), s = Settings(store);
      expect((s.onboarded, s.wasOnboarded, s.lang, s.theme, s.confirmExit), (true, true, 'fr', 'dark', false));
      expect((s.name, s.girl, s.level, s.stream), ('', true, '4AM', ''));
      expect(s.themeMode, ThemeMode.dark);

      await store.flush();
      final text = fileIn(dir).readAsStringSync(), saved = jsonDecode(text) as Map;
      for (final k in ['isGoogleSignedIn', 'accountName', 'accountEmail', 'isGuest', 'isDarkMode', 'hasSeenWalkthrough']) {
        expect(saved.containsKey(k), isFalse, reason: k);
      }
      expect(text, isNot(contains('gmail')));
      expect((saved['profiles'] as List).single, {'id': 'p1', 'name': '', 'gender': 'female', 'levelCode': '4AM', 'streamCode': ''});
    });

    test('a real name is kept', () {
      final dir = tempDir();
      fileIn(dir).writeAsStringSync(jsonEncode(oldState(name: 'سارة', level: '3AS', stream: 'LE')));
      final s = Settings(Store(dir));
      expect((s.name, s.level, s.stream), ('سارة', '3AS', 'LE'));
    });

    test('somebody really called الوليد can type the name again', () async {
      final dir = tempDir();
      fileIn(dir).writeAsStringSync(jsonEncode(oldState()));
      final store = Store(dir);
      Settings(store).update((s) => s.name = 'الوليد');
      await store.flush();
      expect(Settings(Store(dir)).name, 'الوليد');
    });

    test('very old files without a theme, and nonsense values, are accepted', () {
      final dir = tempDir();
      final m = oldState(level: '9XX', stream: '??')
        ..remove('themeModeCode')
        ..['languageCode'] = 'xx'
        ..['activeProfileIndex'] = 12;
      fileIn(dir).writeAsStringSync(jsonEncode(m));
      final s = Settings(Store(dir));
      expect((s.theme, s.lang, s.level, s.stream), ('dark', 'ar', '1AS', 'TC_L'));
    });
  });

  test('a new student starts without a name, an account or invented choices', () {
    final s = Settings(Store(tempDir()));
    expect((s.onboarded, s.name, s.lang, s.theme), (false, '', 'ar', 'system'));
  });

  test('changing the level always leaves a stream that exists there', () {
    final s = Settings(Store(tempDir()));
    s.update((s) => s.level = '1AS');
    expect(s.stream, 'TC_ST');
    s.update((s) => s.level = '2AM');
    expect(s.stream, '');
    s.update((s) => s.level = '2AS');
    expect(s.stream, 'SE');
  });

  group('Progress', () {
    test('remembers the page, the newest document first', () async {
      final dir = tempDir(), store = Store(dir), p = Progress(store);
      final t = DateTime(2026, 12, 29, 10);
      p.opened('a.pdf', 8, t);
      p.atPage('a.pdf', 5);
      p.opened('b.pdf', 3, t.add(const Duration(minutes: 5)));
      p.opened('a.pdf', 8, t.add(const Duration(minutes: 9)));
      await store.flush();
      final again = Progress(Store(dir));
      expect([for (final r in again.recent) (r.path, r.page, r.pages)], [('a.pdf', 5, 8), ('b.pdf', 1, 3)]);
      expect(again.markOf('a.pdf')!.part, 5 / 8);
      expect(again.markOf('a.pdf')!.finished, isFalse);
      again.atPage('a.pdf', 8);
      expect(again.markOf('a.pdf')!.finished, isTrue);
    });

    test('favourites are saved, newest first, and can be removed', () async {
      final dir = tempDir(), store = Store(dir), p = Progress(store);
      expect(p.toggleFavourite('a'), isTrue);
      expect(p.toggleFavourite('b'), isTrue);
      expect(p.toggleFavourite('c'), isTrue);
      expect(p.toggleFavourite('b'), isFalse);
      await store.flush();
      expect(Progress(Store(dir)).favourites, ['c', 'a']);
    });

    test('the list of recent documents does not grow for ever', () {
      final p = Progress(Store(tempDir()));
      for (var i = 0; i < 200; i++) {
        p.opened('$i', 2, DateTime(2026, 12, 29).add(Duration(minutes: i)));
      }
      expect(p.recent.length, 60);
      expect(p.recent.first.path, '199');
    });
  });

  test('the version shown in the app is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line, 'version: $appVersion+$appBuild');
  });
}
