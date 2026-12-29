import 'dart:math' as math;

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
}
