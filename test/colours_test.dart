import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/data/curriculum.dart';
import 'package:study_dz/ui/theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  test('white text can be read on every subject, level and brand colour', () {
    final colours = {
      for (final s in allSubjects) s.id: s.color,
      for (final c in Cycle.values) c.code: c.color,
      'green': Brand.green,
      'red': Brand.red,
      'ember': Brand.ember,
    };
    colours.forEach((name, c) => expect(contrast(Colors.white, c), greaterThanOrEqualTo(4.5), reason: '$name: ${contrast(Colors.white, c).toStringAsFixed(2)}'));
  });

  test('text can be read in the light and dark looks', () {
    for (final l in [Look.light, Look.night]) {
      for (final back in [l.page, l.card, l.tint]) {
        for (final (name, c) in [('ink', l.ink), ('soft', l.soft), ('accent', l.accent)]) {
          expect(contrast(c, back), greaterThanOrEqualTo(4.5), reason: '$name on ${back.value.toRadixString(16)} dark=${l.dark}: ${contrast(c, back).toStringAsFixed(2)}');
        }
      }
      for (final s in allSubjects) {
        final c = contrast(l.onWash(s.color), l.wash(s.color));
        expect(c, greaterThanOrEqualTo(3.9), reason: '${s.id} dark=${l.dark}: ${c.toStringAsFixed(2)}');
      }
    }
  });

  test('the bundled font has every emoji of the app, because old phones miss some', () {
    final known = charactersOf('assets/fonts/NotoColorEmoji-Symbols.ttf');
    expect(known, hasLength(greaterThan(30)));
    for (final sign in {
      for (final s in allSubjects) s.emoji,
      for (final c in Cycle.values) c.emoji,
      for (final l in levels) for (final s in streamsOf(l.code)) s.emoji,
      '👧🏻', '👦🏻', '🌟', '👏', '✅', '💪', '🔥',
    }..remove('ⵣ')) {
      // FE0F only says "in colour", it is not a sign of its own.
      expect(known, containsAll(sign.runes.where((c) => c != 0xFE0F)), reason: '$sign is missing in assets/fonts/NotoColorEmoji-Symbols.ttf');
    }
  });
}

/// Reads the list of characters (the table "cmap", format 12) of a font file.
Set<int> charactersOf(String path) {
  final d = ByteData.sublistView(File(path).readAsBytesSync());
  final cmap = [
    for (var i = 12; i < 12 + 16 * d.getUint16(4); i += 16)
      if (String.fromCharCodes([for (var k = 0; k < 4; k++) d.getUint8(i + k)]) == 'cmap') d.getUint32(i + 8),
  ].single;
  final found = <int>{};
  for (var i = 0; i < d.getUint16(cmap + 2); i++) {
    final t = cmap + d.getUint32(cmap + 8 + 8 * i);
    if (d.getUint16(t) != 12) continue;
    for (var g = t + 16; g < t + 16 + 12 * d.getUint32(t + 12); g += 12) {
      found.addAll([for (var c = d.getUint32(g); c <= d.getUint32(g + 4); c++) c]);
    }
  }
  return found;
}
