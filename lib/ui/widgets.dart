import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'symbol.dart';
import 'theme.dart';

/// Quick at the start, soft at the end.
const easeOutStrong = Cubic(.23, 1, .32, 1);

bool calm(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Says whether the keyboard is open. Inside a tab MediaQuery cannot tell, because the page around the tab
/// has already made room for the keyboard.
class Keyboard extends InheritedWidget {
  const Keyboard({super.key, required this.open, required super.child});
  final bool open;

  static bool isOpen(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Keyboard>()?.open ?? false;

  @override
  bool updateShouldNotify(Keyboard old) => open != old.open;
}

/// A raised surface that sinks when pressed, like a real key.
class Pop extends StatefulWidget {
  const Pop({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.edge,
    this.border,
    this.radius = 20,
    this.depth = 4,
    this.padding = const EdgeInsets.all(14),
    this.label,
    this.selected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color, edge, border;
  final double radius, depth;
  final EdgeInsetsGeometry padding;

  /// Read aloud instead of the content.
  final String? label;
  final bool? selected;

  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), color = widget.color ?? look.card;
    final edge = widget.edge ?? (widget.color == null ? look.line : edgeOf(color));
    final radius = BorderRadius.circular(widget.radius), d = widget.depth;
    final face = TweenAnimationBuilder<double>(
      tween: Tween(end: _down ? 1 : 0),
      duration: Duration(milliseconds: _down ? 60 : 160),
      curve: easeOutStrong,
      builder: (_, t, child) => Transform.translate(
        offset: Offset(0, d * t),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: radius,
            border: Border.all(color: widget.border ?? edge, width: 2),
            boxShadow: d == 0 ? null : [BoxShadow(color: edge, offset: Offset(0, d * (1 - t)))],
          ),
          child: child,
        ),
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );
    final body = Padding(padding: EdgeInsets.only(bottom: d), child: face);
    if (widget.onTap == null) return body;
    return Semantics(
      container: true, // otherwise a screen reader takes a whole sheet with one button for the button
      button: true,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap!();
        },
        child: body,
      ),
    );
  }
}

/// The top of a scrolling page. When it grows or shrinks out of sight, what is below stays where it is.
class SteadyHeader extends SliverToBoxAdapter {
  const SteadyHeader({super.key, super.child});

  @override
  RenderSliverToBoxAdapter createRenderObject(BuildContext context) => _RenderSteadyHeader();
}

class _RenderSteadyHeader extends RenderSliverToBoxAdapter {
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    final before = _height, offset = constraints.scrollOffset, now = _height = geometry!.scrollExtent;
    if (before != null && now != before && offset > 0) {
      geometry = SliverGeometry(scrollOffsetCorrection: math.max(now - before, -offset));
    }
  }
}

/// The main button of a screen.
class PopButton extends StatelessWidget {
  const PopButton(this.text, {super.key, this.onTap, this.icon, this.color = Brand.green, this.textColor, this.wide = true, this.small = false});

  final String text;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final Color? textColor;
  final bool wide, small;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), off = onTap == null;
    final bg = off ? look.line : color;
    final fg = off ? look.soft : textColor ?? (color.computeLuminance() > .4 ? Brand.ink : Colors.white);
    return Pop(
      onTap: onTap,
      color: bg,
      radius: small ? 14 : 18,
      depth: small ? 3 : 4,
      padding: EdgeInsets.symmetric(horizontal: small ? 14 : 18, vertical: small ? 8 : 13),
      child: Row(
        mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: small ? 18 : 22, color: fg), const SizedBox(width: 8)],
          Flexible(
            child: Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: fg, fontSize: small ? 14 : 16.5, height: 1.3, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

/// One line of text that gets smaller instead of being cut.
class FitText extends StatelessWidget {
  const FitText(this.text, {super.key, this.style, this.textScaler, this.alignment = Alignment.center});
  final String text;
  final TextStyle? style;
  final TextScaler? textScaler;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: Text(text, maxLines: 1, softWrap: false, textScaler: textScaler, style: style));
}

/// Text on several lines that gets a little smaller rather than being broken in the middle of a word.
/// It needs a width, so it cannot be used where Flutter measures children first (IntrinsicWidth).
class WordText extends StatelessWidget {
  const WordText(this.text, {super.key, this.style, this.textAlign, this.maxLines});
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final base = DefaultTextStyle.of(context).style.merge(style), scaler = MediaQuery.textScalerOf(context);
        var longest = 0.0;
        if (box.hasBoundedWidth) {
          final p = TextPainter(textDirection: Directionality.of(context), textScaler: scaler);
          for (final word in text.split(' ')) {
            p
              ..text = TextSpan(text: word, style: base)
              ..layout();
            longest = math.max(longest, p.width);
          }
          p.dispose();
        }
        final part = longest > box.maxWidth ? math.max(.6, box.maxWidth / longest * .985) : 1.0;
        return Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          style: part == 1 ? style : base.copyWith(fontSize: (base.fontSize ?? 14) * part),
        );
      });
}

/// A choice in a row of choices.
class PopChip extends StatelessWidget {
  const PopChip(this.text, {super.key, required this.selected, required this.onTap, this.color = Brand.green, this.icon, this.emoji, this.end});

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  /// [icon] stands before the text and [end] after it.
  final IconData? icon, end;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), fg = selected ? Colors.white : look.ink;
    return Pop(
      onTap: onTap,
      selected: selected,
      color: selected ? color : look.card,
      edge: selected ? null : look.line,
      radius: 14,
      depth: 3,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (emoji != null) ...[Symbol(emoji!, size: 15, color: fg), const SizedBox(width: 6)],
        if (icon != null) ...[Icon(icon, size: 17, color: selected ? Colors.white : look.soft), const SizedBox(width: 5)],
        Flexible(child: Text(text, style: TextStyle(color: fg, fontSize: 14, height: 1.35, fontWeight: FontWeight.w700))),
        if (end != null) ...[const SizedBox(width: 6), Icon(end, size: 18, color: selected ? Colors.white : look.soft)],
      ]),
    );
  }
}

/// A row of chips that scrolls sideways.
class ChipRow extends StatelessWidget {
  const ChipRow(this.children, {super.key, this.padding = const EdgeInsets.symmetric(horizontal: 16)});
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: padding,
          child: Row(children: [
            for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(width: 8), c],
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Row(children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(text, style: TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w800, color: look.ink)),
        ),
      ),
      if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
    ]);
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, required this.color, this.icon, this.solid = false});
  final String text;
  final Color color;
  final IconData? icon;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), fg = solid ? Colors.white : look.onWash(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: solid ? color : look.wash(color), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13.5, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(text, style: TextStyle(fontSize: 12.5, height: 1.45, fontWeight: FontWeight.w700, color: fg))),
      ]),
    );
  }
}

/// A thick rounded progress bar.
class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.color = Brand.greenBright, this.height = 12, this.track});
  final double value, height;
  final Color color;
  final Color? track;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          color: track ?? Look.of(context).line,
          alignment: AlignmentDirectional.centerStart,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value.clamp(0, 1)),
            duration: calm(context) ? Duration.zero : const Duration(milliseconds: 500),
            curve: easeOutStrong,
            builder: (_, v, __) => FractionallySizedBox(
              widthFactor: v,
              heightFactor: 1,
              child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
            ),
          ),
        ),
      );
}

class Ring extends StatelessWidget {
  const Ring(this.value, {super.key, this.size = 64, this.stroke = 8, this.color = Brand.greenBright, this.track, this.child});
  final double value, size, stroke;
  final Color color;
  final Color? track;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, 1)),
          duration: calm(context) ? Duration.zero : const Duration(milliseconds: 600),
          curve: easeOutStrong,
          builder: (_, v, c) => CustomPaint(painter: _RingPainter(v, stroke, color, track ?? Look.of(context).line), child: c),
          child: Center(child: child),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.color, this.track);
  final double v, stroke;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(center: size.center(Offset.zero), radius: (size.shortestSide - stroke) / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    if (v > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color || o.track != track;
}

/// Lets the parts of a screen arrive one after the other the first time it is shown.
class Arrive extends StatefulWidget {
  const Arrive(this.order, {super.key, required this.child});
  final int order;
  final Widget child;

  @override
  State<Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<Arrive> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (calm(context)) {
      _c.value = 1;
    } else {
      Future<void>.delayed(Duration(milliseconds: 45 * math.min(widget.order, 6)), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: easeOutStrong);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(a), child: widget.child),
    );
  }
}

/// Eight-pointed stars, as in Algerian tile work. Drawn very lightly behind headers.
class TilePattern extends CustomPainter {
  const TilePattern(this.color, {this.step = 46});
  final Color color;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.clipRect(Offset.zero & size);
    for (var y = 0.0, row = 0; y < size.height + step; y += step * .86, row++) {
      for (var x = row.isOdd ? step / 2 : 0.0; x < size.width + step; x += step) {
        final path = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? step * .36 : step * .27, a = math.pi / 8 * i;
          final o = Offset(x + r * math.cos(a), y + r * math.sin(a));
          i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(path..close(), p);
      }
    }
  }

  @override
  bool shouldRepaint(TilePattern o) => o.color != color || o.step != step;
}

Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom), child: builder(c)),
    );

void toast(BuildContext context, String text, {String? action, VoidCallback? onAction}) {
  final m = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(text),
    duration: Duration(seconds: action == null ? 3 : 6),
    action: action == null ? null : SnackBarAction(label: action, onPressed: onAction!),
  ));
}
