import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'widgets.dart';

enum Mood { happy, cheer, sleepy, worried }

/// The app's mascot: a fennec, the national animal of Algeria.
class Fennec extends StatefulWidget {
  const Fennec({super.key, this.size = 96, this.mood = Mood.happy, this.cap = false, this.alive = true});
  final double size;
  final Mood mood;

  /// Wears a graduation cap.
  final bool cap;

  /// Blinks and moves its ears from time to time.
  final bool alive;

  @override
  State<Fennec> createState() => _FennecState();
}

class _FennecState extends State<Fennec> with SingleTickerProviderStateMixin {
  /// Where the painter shows a blink and a move of the ear, and how long the fennec rests before each.
  static const _moves = [(from: .395, to: .49, rest: 3400), (from: .70, to: .80, rest: 3000)];

  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
  Timer? _next;
  int _move = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rest();
  }

  /// Waits for the next move. Nothing is drawn meanwhile: an animation that never stops empties the
  /// battery of a weak phone. On a hidden page the fennec does not move at all.
  void _rest() {
    _next?.cancel();
    if (!widget.alive || calm(context) || !TickerMode.of(context)) {
      _c.value = 0;
      return;
    }
    final m = _moves[_move];
    _next = Timer(Duration(milliseconds: m.rest), () {
      _move = (_move + 1) % _moves.length;
      _c.value = m.from;
      _c.animateTo(m.to, duration: _c.duration! * (m.to - m.from)).whenComplete(() {
        if (mounted) _rest();
      });
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: RepaintBoundary(
            child: CustomPaint(size: Size.square(widget.size), painter: _FennecPainter(_c, widget.mood, widget.cap)),
          ),
        ),
      );
}

class _FennecPainter extends CustomPainter {
  _FennecPainter(this.time, this.mood, this.cap) : super(repaint: time);
  final Animation<double> time;
  final Mood mood;
  final bool cap;

  static const _fur = Color(0xFFF3B469), _shade = Color(0xFFDE9142), _cream = Color(0xFFFFF1DC), _inner = Color(0xFFF7CDA4);
  static const _dark = Color(0xFF3A2415);

  /// A short bump around [at] on the 0..1 clock.
  double _bump(double at, double width) {
    final d = (time.value - at).abs() / width;
    return d >= 1 ? 0 : math.cos(d * math.pi / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    final blink = mood == Mood.sleepy ? 1.0 : math.max(_bump(.42, .022), _bump(.47, .018));
    final twitch = _bump(.75, .05) * .10;
    final droop = switch (mood) { Mood.sleepy => .22, Mood.worried => .30, _ => 0.0 };
    _ear(canvas, true, droop + twitch);
    _ear(canvas, false, droop);

    final p = Paint()..isAntiAlias = true;
    // Head
    final head = Path()
      ..moveTo(50, 36)
      ..cubicTo(68, 35, 84, 47, 85, 63)
      ..cubicTo(86, 74, 71, 80, 62, 88)
      ..cubicTo(57, 93.5, 43, 93.5, 38, 88)
      ..cubicTo(29, 80, 14, 74, 15, 63)
      ..cubicTo(16, 47, 32, 35, 50, 36)
      ..close();
    canvas.drawPath(head, p..color = _fur);
    // Light cheeks and muzzle
    canvas.save();
    canvas.clipPath(head);
    canvas.drawPath(
      Path()
        ..moveTo(8, 60)
        ..cubicTo(28, 58, 41, 62, 46, 73)
        ..cubicTo(48, 76, 52, 76, 54, 73)
        ..cubicTo(59, 62, 72, 58, 92, 60)
        ..lineTo(92, 100)
        ..lineTo(8, 100)
        ..close(),
      p..color = _cream,
    );
    canvas.drawPath(
      Path()
        ..moveTo(44, 34)
        ..quadraticBezierTo(47, 46, 50, 50)
        ..quadraticBezierTo(53, 46, 56, 34)
        ..close(),
      p..color = _shade.withOpacity(.55),
    );
    canvas.restore();

    _eye(canvas, 34, blink);
    _eye(canvas, 66, blink);
    if (mood == Mood.happy || mood == Mood.cheer) {
      p.color = const Color(0xFFF58E72).withOpacity(.55);
      canvas.drawOval(Rect.fromCenter(center: const Offset(24.5, 70), width: 9, height: 5.6), p);
      canvas.drawOval(Rect.fromCenter(center: const Offset(75.5, 70), width: 9, height: 5.6), p);
    }

    // Nose and mouth
    canvas.drawPath(
      Path()
        ..moveTo(45.2, 74.4)
        ..quadraticBezierTo(50, 71.6, 54.8, 74.4)
        ..quadraticBezierTo(53.4, 79.6, 50, 79.8)
        ..quadraticBezierTo(46.6, 79.6, 45.2, 74.4)
        ..close(),
      p..color = _dark,
    );
    final line = Paint()
      ..color = _dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    switch (mood) {
      case Mood.cheer:
        canvas.drawPath(
          Path()
            ..moveTo(43.5, 82.4)
            ..quadraticBezierTo(50, 84.4, 56.5, 82.4)
            ..quadraticBezierTo(55, 90, 50, 90)
            ..quadraticBezierTo(45, 90, 43.5, 82.4)
            ..close(),
          p..color = const Color(0xFFC8443F),
        );
      case Mood.worried:
        canvas.drawArc(const Rect.fromLTRB(45, 83.4, 55, 90), math.pi * 1.15, math.pi * .7, false, line);
      case Mood.happy || Mood.sleepy:
        canvas.drawArc(const Rect.fromLTRB(42.4, 78, 50, 85.4), .35, math.pi * .72, false, line);
        canvas.drawArc(const Rect.fromLTRB(50, 78, 57.6, 85.4), .55, math.pi * .72, false, line);
    }
    if (cap) _cap(canvas);
    canvas.restore();
  }

  void _ear(Canvas canvas, bool left, double droop) {
    canvas.save();
    if (!left) {
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
    }
    canvas.translate(29, 48);
    canvas.rotate(-droop);
    canvas.translate(-29, -48);
    final p = Paint()..isAntiAlias = true;
    canvas.drawPath(
      Path()
        ..moveTo(17, 57)
        ..cubicTo(6, 40, 3, 17, 8.5, 5.6)
        ..cubicTo(10, 2.6, 13, 2.8, 15.4, 5)
        ..cubicTo(27, 14, 40, 26, 45, 42)
        ..close(),
      p..color = _fur,
    );
    canvas.drawPath(
      Path()
        ..moveTo(20.5, 50)
        ..cubicTo(12.5, 36, 10, 21, 12.6, 12.4)
        ..cubicTo(22, 20, 32, 29.4, 36.6, 41)
        ..close(),
      p..color = _inner,
    );
    canvas.restore();
  }

  void _eye(Canvas canvas, double x, double blink) {
    final p = Paint()..color = _dark;
    final line = Paint()
      ..color = _dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    if (mood == Mood.cheer) {
      canvas.drawArc(Rect.fromCenter(center: Offset(x, 62.6), width: 11, height: 10), math.pi * 1.1, math.pi * .8, false, line);
      return;
    }
    if (blink > .6) {
      canvas.drawArc(Rect.fromCenter(center: Offset(x, 58), width: 10.5, height: 7), math.pi * .12, math.pi * .76, false, line);
      return;
    }
    canvas.drawOval(Rect.fromCenter(center: Offset(x, 59), width: 9.6, height: 12.4 * (1 - blink)), p);
    if (blink < .2) {
      canvas.drawCircle(Offset(x + 1.8, 56), 1.9, p..color = Colors.white);
      canvas.drawCircle(Offset(x - 1.6, 61.6), .9, p..color = Colors.white);
    }
    if (mood == Mood.worried) {
      final inner = x < 50 ? 1 : -1;
      canvas.drawLine(Offset(x - 5.0 * inner, 50.6), Offset(x + 4.6 * inner, 47.4), line..strokeWidth = 2);
    }
  }

  void _cap(Canvas canvas) {
    final p = Paint()..isAntiAlias = true;
    canvas.drawPath(
      Path()
        ..moveTo(35, 33)
        ..lineTo(65, 33)
        ..lineTo(65, 41)
        ..quadraticBezierTo(50, 46.5, 35, 41)
        ..close(),
      p..color = const Color(0xFF0C4F2A),
    );
    canvas.drawPath(
      Path()
        ..moveTo(50, 19)
        ..lineTo(76, 28.4)
        ..lineTo(50, 37.8)
        ..lineTo(24, 28.4)
        ..close(),
      p..color = const Color(0xFF147A42),
    );
    canvas.drawLine(
      const Offset(50, 28.4),
      const Offset(71, 31.4),
      Paint()
        ..color = const Color(0xFFF5B800)
        ..strokeWidth = 1.7,
    );
    canvas.drawLine(
      const Offset(71, 31.4),
      const Offset(71, 41),
      Paint()
        ..color = const Color(0xFFF5B800)
        ..strokeWidth = 1.7,
    );
    canvas.drawCircle(const Offset(71, 42.6), 2.5, p..color = const Color(0xFFF5B800));
  }

  @override
  bool shouldRepaint(_FennecPainter o) => o.mood != mood || o.cap != cap;
}

/// The mascot with something to say.
class FennecSays extends StatelessWidget {
  const FennecSays(this.text, {super.key, this.mood = Mood.happy, this.size = 92, this.action, this.onAction});
  final String text;
  final Mood mood;
  final double size;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Fennec(size: size, mood: mood),
        const SizedBox(height: 10),
        WordText(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w700)),
        if (action != null) ...[const SizedBox(height: 14), PopButton(action!, onTap: onAction, wide: false)],
      ]);
}
