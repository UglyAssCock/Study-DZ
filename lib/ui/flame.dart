import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/dates.dart';
import 'theme.dart';
import 'widgets.dart';

/// The streak flame. Grey when today's goal has not been reached yet.
class Flame extends StatelessWidget {
  const Flame({super.key, this.size = 26, this.on = true});
  final double size;
  final bool on;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(size), painter: _FlamePainter(on, Look.of(context).dark)),
      );
}

class _FlamePainter extends CustomPainter {
  const _FlamePainter(this.on, this.dark);
  final bool on, dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final outer = Path()
      ..moveTo(12.6, 1.2)
      ..cubicTo(13.2, 5.6, 19.4, 8.0, 19.8, 14.4)
      ..cubicTo(20.1, 19.4, 16.6, 22.8, 12, 22.8)
      ..cubicTo(7.4, 22.8, 4.1, 19.6, 4.2, 15)
      ..cubicTo(4.3, 12, 5.8, 9.9, 7.0, 8.2)
      ..cubicTo(7.3, 10.2, 8.1, 11.2, 9.1, 11.5)
      ..cubicTo(8.5, 7.6, 9.9, 3.9, 12.6, 1.2)
      ..close();
    final inner = Path()
      ..moveTo(12.4, 11.4)
      ..cubicTo(12.9, 13.6, 15.7, 14.6, 15.7, 17.6)
      ..cubicTo(15.7, 19.9, 14.1, 21.4, 12.1, 21.4)
      ..cubicTo(10, 21.4, 8.4, 19.9, 8.4, 17.8)
      ..cubicTo(8.4, 16.2, 9.3, 15.2, 9.9, 14.3)
      ..cubicTo(10.3, 15, 10.7, 15.3, 11.2, 15.4)
      ..cubicTo(10.9, 14, 11.4, 12.5, 12.4, 11.4)
      ..close();
    final p = Paint()..isAntiAlias = true;
    if (on) {
      p.shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF9A1F), Color(0xFFF2541B)])
          .createShader(const Rect.fromLTWH(0, 0, 24, 24));
      canvas.drawPath(outer, p);
      canvas.drawPath(inner, Paint()..color = const Color(0xFFFFD23F));
    } else {
      canvas.drawPath(outer, p..color = dark ? const Color(0xFF4A5C50) : const Color(0xFFB9C6BC));
      canvas.drawPath(inner, Paint()..color = dark ? const Color(0xFF6B7F72) : const Color(0xFFDCE4DD));
    }
  }

  @override
  bool shouldRepaint(_FlamePainter o) => o.on != on || o.dark != dark;
}

/// The seven days of this week, Sunday first, with the days on which the goal was reached.
class WeekRow extends StatelessWidget {
  const WeekRow({super.key, this.onDark = false});

  /// Drawn on a coloured background.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), today = dayOf(app.now()), first = weekStart(today);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Builder(builder: (context) {
            final day = addDays(first, i), done = app.streak.isDone(day), frozen = app.streak.isFrozen(day), isToday = day == today;
            return Semantics(
              label: '${weekdayName(day.weekday, app.lang)}${done ? ' ✓' : ''}',
              excludeSemantics: true,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FitText(
                  weekdayName(day.weekday, app.lang, short: true),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                    color: onDark ? Colors.white.withOpacity(isToday ? 1 : .8) : (isToday ? look.ink : look.soft),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done
                        ? Brand.flame
                        : frozen
                            ? const Color(0xFF3AA5E8)
                            : onDark
                                ? Colors.white.withOpacity(.16)
                                : look.line,
                    border: isToday && !done ? Border.all(color: onDark ? Colors.white : Brand.flame, width: 2.4) : null,
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
                      : frozen
                          ? const Icon(Icons.ac_unit_rounded, size: 18, color: Colors.white)
                          : null,
                ),
              ]),
            );
          }),
      ],
    );
  }
}

/// Paper pieces that fall once.
class Confetti extends StatefulWidget {
  const Confetti({super.key, this.pieces = 90});
  final int pieces;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!calm(context) && !_c.isAnimating && !_c.isCompleted) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c, widget.pieces)));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time, this.pieces) : super(repaint: time);
  final Animation<double> time;
  final int pieces;

  static const _colors = [Brand.gold, Brand.flame, Color(0xFF3AA5E8), Color(0xFFE5406B), Color(0xFF8E5BE8), Colors.white];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    if (t == 0 || t == 1) return;
    final p = Paint();
    for (var i = 0; i < pieces; i++) {
      double r(int k) => (math.sin(i * 127.1 + k * 311.7) * 43758.5453) % 1;
      final delay = r(1) * .25, life = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (life <= 0) continue;
      final x = size.width * r(2) + math.sin(life * 7 + r(3) * 6) * 22;
      final y = -30 + (size.height * (.75 + r(4) * .5) + 30) * (life * .55 + life * life * .45);
      p.color = _colors[i % _colors.length].withOpacity(life > .8 ? (1 - life) * 5 : 1);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(life * (6 + r(5) * 9) * (i.isEven ? 1 : -1));
      final w = 7 + r(6) * 6, h = w * (.35 + .65 * math.cos(life * 11 + i).abs());
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), const Radius.circular(2)), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.pieces != pieces;
}
