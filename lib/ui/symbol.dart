import 'package:flutter/material.dart';

/// The emoji of a subject, a stream or a cycle. The Tamazight letter ⵣ is drawn, because many phones have
/// no font for it.
class Symbol extends StatelessWidget {
  const Symbol(this.emoji, {super.key, this.size = 22, this.color = Colors.white});
  final String emoji;
  final double size;

  /// Only used for the drawn letter.
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: emoji == 'ⵣ'
            ? CustomPaint(size: Size.square(size * 1.12), painter: _Yaz(color))
            : Text(emoji, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: size, height: 1.2, color: color)),
      );
}

class _Yaz extends CustomPainter {
  const _Yaz(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * .13
      ..strokeCap = StrokeCap.round;
    final w = s.width, h = s.height;
    canvas
      ..drawLine(Offset(w * .5, h * .08), Offset(w * .5, h * .92), p)
      ..drawPath(Path()..moveTo(w * .16, h * .1)..quadraticBezierTo(w * .16, h * .42, w * .5, h * .42)..quadraticBezierTo(w * .84, h * .42, w * .84, h * .1), p)
      ..drawPath(Path()..moveTo(w * .16, h * .9)..quadraticBezierTo(w * .16, h * .58, w * .5, h * .58)..quadraticBezierTo(w * .84, h * .58, w * .84, h * .9), p);
  }

  @override
  bool shouldRepaint(_Yaz old) => old.color != color;
}
