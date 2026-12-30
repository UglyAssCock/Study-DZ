import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Brand {
  static const green = Color(0xFF147A42);
  static const greenDark = Color(0xFF0C4F2A);
  static const greenBright = Color(0xFF22A861);
  static const gold = Color(0xFFF5B800);
  static const flame = Color(0xFFFF7A1A);

  /// The same colour for buttons and text: white can be read on it.
  static const ember = Color(0xFFC6430B);
  static const red = Color(0xFFD23B3B);
  static const ink = Color(0xFF14241A);
}

/// Colours that differ between the light and dark looks.
@immutable
class Look extends ThemeExtension<Look> {
  const Look({
    required this.page,
    required this.card,
    required this.line,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.tint,
    required this.dark,
  });

  /// Background, cards, card borders, text, secondary text, green text and a light green surface.
  final Color page, card, line, ink, soft, accent, tint;
  final bool dark;

  static const light = Look(
    page: Color(0xFFF3F7F0),
    card: Colors.white,
    line: Color(0xFFDDE6D8),
    ink: Brand.ink,
    soft: Color(0xFF55675B),
    accent: Brand.green,
    tint: Color(0xFFE2F3E7),
    dark: false,
  );

  static const night = Look(
    page: Color(0xFF0E1611),
    card: Color(0xFF18231C),
    line: Color(0xFF2B3A30),
    ink: Color(0xFFEDF5EE),
    soft: Color(0xFFA3B5A8),
    accent: Color(0xFF5DD695),
    tint: Color(0xFF1B3325),
    dark: true,
  );

  static Look of(BuildContext context) => Theme.of(context).extension<Look>()!;

  /// A pale version of a subject colour for backgrounds, and a readable one for text on it.
  Color wash(Color c) => dark ? Color.alphaBlend(c.withOpacity(.26), card) : Color.alphaBlend(c.withOpacity(.11), Colors.white);
  Color onWash(Color c) => dark ? Color.lerp(c, Colors.white, .55)! : c;

  @override
  Look copyWith() => this;

  @override
  Look lerp(Look? other, double t) => t < .5 ? this : other ?? this;
}

/// The lower edge of a raised button or card.
Color edgeOf(Color c) => HSLColor.fromColor(c).withLightness((HSLColor.fromColor(c).lightness * .72).clamp(0, 1)).toColor();

/// The emoji of the app, so that they look the same everywhere: old phones do not know the newer ones, and
/// Android 7 shows none. The file only holds the signs that the app uses. For a new one, open
/// https://fonts.googleapis.com/css2?family=Noto+Color+Emoji&text= followed by all the signs, download the font
/// it names and convert it to ttf (a test checks that none is missing).
const symbolFonts = ['Symbols'];

ThemeData buildTheme(Look look) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.green,
    brightness: look.dark ? Brightness.dark : Brightness.light,
    primary: look.dark ? const Color(0xFF2FB56C) : Brand.green,
    onPrimary: Colors.white,
    secondary: Brand.gold,
    onSecondary: Brand.ink,
    surface: look.card,
    onSurface: look.ink,
    error: Brand.red,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Baloo',
    fontFamilyFallback: symbolFonts,
    scaffoldBackgroundColor: look.page,
    splashFactory: InkSparkle.splashFactory,
  );
  // Baloo starts at medium weight, and Arabic needs a little more room between lines.
  TextTheme text(TextTheme t) => t.apply(bodyColor: look.ink, displayColor: look.ink);
  final round = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return base.copyWith(
    extensions: [look],
    textTheme: text(base.textTheme),
    dividerTheme: DividerThemeData(color: look.line, thickness: 1.4, space: 1.4),
    appBarTheme: AppBarTheme(
      backgroundColor: look.page,
      foregroundColor: look.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'Baloo', fontSize: 19, fontWeight: FontWeight.w800, color: look.ink),
      systemOverlayStyle: overlay(look.dark),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: look.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: TextStyle(color: look.soft, fontWeight: FontWeight.w500),
      hintStyle: TextStyle(color: look.soft, fontWeight: FontWeight.w500),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: look.line, width: 2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 2.4)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Brand.red, width: 2)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Brand.red, width: 2.4)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: look.page,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      showDragHandle: true,
      dragHandleColor: look.line,
    ),
    dialogTheme: DialogTheme(
      backgroundColor: look.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: TextStyle(fontFamily: 'Baloo', fontSize: 20, fontWeight: FontWeight.w800, color: look.ink),
      contentTextStyle: TextStyle(fontFamily: 'Baloo', fontSize: 15.5, height: 1.5, fontWeight: FontWeight.w500, color: look.ink),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: look.card,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: look.line, width: 2)),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: 'Baloo', fontSize: 15.5, fontWeight: FontWeight.w700, color: look.ink)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: look.dark ? const Color(0xFF2B3A30) : Brand.ink,
      contentTextStyle: const TextStyle(fontFamily: 'Baloo', fontSize: 14.5, fontWeight: FontWeight.w500, color: Colors.white),
      actionTextColor: Brand.gold,
      shape: round,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: round,
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontFamily: 'Baloo', fontSize: 15.5, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: look.accent,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: 'Baloo', fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Brand.greenBright : look.line),
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : look.soft),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: Brand.greenBright, linearTrackColor: look.line, circularTrackColor: look.line),
  );
}

SystemUiOverlayStyle overlay(bool dark) => (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
    .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent, systemNavigationBarDividerColor: Colors.transparent);
