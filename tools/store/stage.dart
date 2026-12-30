import 'package:flutter/material.dart';
import 'package:study_dz/ui/theme.dart';
import 'package:study_dz/ui/widgets.dart';

/// The picture around the app: green background, headline, and a frame with the real app inside.

const stageYellow = Color(0xFFF7BA00), stageDeep = Color(0xFF0C5A2E);
const _base = Color(0xFF157A41);

/// Text on the stage. It stands outside the app, so it brings its own direction and font.
class Say extends StatelessWidget {
  const Say(this.text, {super.key, required this.size, this.color = Colors.white, this.weight = FontWeight.w800, this.height = 1.25, this.align = TextAlign.center});
  final String text;
  final double size, height;
  final Color color;
  final FontWeight weight;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: align,
        textDirection: TextDirection.rtl,
        textScaler: TextScaler.noScaling,
        style: TextStyle(fontFamily: 'Baloo', fontFamilyFallback: symbolFonts, fontSize: size, height: height, fontWeight: weight, color: color, decoration: TextDecoration.none),
      );
}

/// Large circles, the star pattern of the app, and a darker floor under a yellow line.
class Backdrop extends CustomPainter {
  const Backdrop({this.floor = .79, this.shift = 0});

  /// Where the floor begins, as a part of the height. More than 1: no floor.
  final double floor;

  /// Moves the circles a little, for the video.
  final double shift;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.clipRect(Offset.zero & s);
    canvas.drawRect(Offset.zero & s, Paint()..color = _base);
    final d = s.shortestSide;
    canvas.drawCircle(Offset(s.width * .06 + d * .03 * shift, s.height * .03), d * .34, Paint()..color = const Color(0xFF126B38));
    canvas.drawCircle(Offset(s.width * .985, s.height * .27 - d * .04 * shift), d * .27, Paint()..color = const Color(0xFF1B8C4D));
    canvas.save();
    TilePattern(const Color(0x0DFFFFFF), step: d * .118).paint(canvas, s);
    canvas.restore();
    if (floor < 1) {
      canvas.drawRect(Rect.fromLTRB(0, s.height * floor, s.width, s.height), Paint()..color = stageDeep);
      canvas.drawRect(Rect.fromLTWH(0, s.height * floor, s.width, d * .009), Paint()..color = stageYellow);
    }
  }

  @override
  bool shouldRepaint(Backdrop o) => o.floor != floor || o.shift != shift;
}

/// The yellow label over the headline.
class Label extends StatelessWidget {
  const Label(this.text, {super.key, this.size = 38});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: stageYellow, borderRadius: BorderRadius.circular(size * 2)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(size * .95, size * .3, size * .95, size * .16),
          child: Say(text, size: size, color: const Color(0xFF0B3B20), height: 1.4),
        ),
      );
}

/// A thin dark frame. [size] is the size of the screen in the units of the app, [scale] how large it is drawn.
class Frame extends StatelessWidget {
  const Frame({super.key, required this.child, required this.scale, this.size = const Size(360, 780), this.whiteBar = false, this.time = '17:20'});
  final Widget child;
  final double scale;
  final Size size;

  /// The clock and the signs beside it are white: for pages with a dark top.
  final bool whiteBar;
  final String time;

  static const edge = 8.0;

  static Size outer(Size screen, double scale) => Size((screen.width + 2 * edge) * scale, (screen.height + 2 * edge) * scale);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
        size: outer(size, scale),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF101A14),
            borderRadius: BorderRadius.circular(42 * scale),
            border: Border.all(color: const Color(0xFF2F4438), width: 1.6 * scale),
            boxShadow: [BoxShadow(color: const Color(0x66052414), blurRadius: 26 * scale, offset: Offset(0, 12 * scale))],
          ),
          child: Padding(
            padding: EdgeInsets.all(edge * scale),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34 * scale),
              child: FittedBox(child: Screen(size: size, scale: scale, whiteBar: whiteBar, time: time, child: child)),
            ),
          ),
        ),
      );
}

/// What stands on the glass of the phone: the app, the clock with its signs, and the line for gestures.
class Screen extends StatelessWidget {
  const Screen({super.key, required this.size, required this.scale, this.whiteBar = false, this.time = '17:20', required this.child});
  final Size size;
  final double scale;
  final bool whiteBar;
  final String time;
  final Widget child;

  static const top = 30.0, bottom = 18.0;

  @override
  Widget build(BuildContext context) {
    final ink = whiteBar ? Colors.white : const Color(0xFF1B2A21);
    return SizedBox.fromSize(
      size: size,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          devicePixelRatio: scale,
          padding: const EdgeInsets.only(top: top, bottom: bottom),
          viewPadding: const EdgeInsets.only(top: top, bottom: bottom),
        ),
        child: Stack(textDirection: TextDirection.ltr, children: [
          Positioned.fill(child: child),
          Positioned(
            left: 22,
            right: 22,
            top: 7,
            child: IgnorePointer(
              child: Row(textDirection: TextDirection.rtl, children: [
                Say(time, size: 13.5, color: ink, weight: FontWeight.w700, height: 1.3),
                const Spacer(),
                for (final i in const [Icons.wifi_rounded, Icons.signal_cellular_alt_rounded, Icons.battery_full_rounded])
                  Padding(padding: const EdgeInsets.only(right: 3), child: Icon(i, size: 15, color: ink, textDirection: TextDirection.ltr)),
              ]),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 7,
            child: IgnorePointer(
              child: Center(child: Container(width: 104, height: 4, decoration: BoxDecoration(color: const Color(0x8C1B2A21), borderRadius: BorderRadius.circular(2)))),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A coloured square with a sign, stuck on the edge of the phone.
class Sticker extends StatelessWidget {
  const Sticker(this.sign, this.color, {super.key, this.left, this.right, required this.top, this.size = 150, this.angle = 0});
  final String sign;
  final Color color;
  final double? left, right;
  final double top, size, angle;

  @override
  Widget build(BuildContext context) => Positioned(
        left: left,
        right: right,
        top: top,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(size * .28),
              border: Border.all(color: Colors.white, width: size * .055),
              boxShadow: const [BoxShadow(color: Color(0x55052414), blurRadius: 30, offset: Offset(0, 14))],
            ),
            child: Text(sign, textScaler: TextScaler.noScaling, textDirection: TextDirection.ltr, style: TextStyle(fontFamily: 'Symbols', fontSize: size * .5, height: 1.2, decoration: TextDecoration.none)),
          ),
        ),
      );
}
