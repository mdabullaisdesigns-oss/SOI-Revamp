import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;

/// The SOI design system, taken from the website and the current app (app/src/app.css).
class SoiColors {
  static const teal = Color(0xFF204E60);
  static const tealDark = Color(0xFF173A48);
  static const tealDeep = Color(0xFF132F3B);
  static const gold = Color(0xFFD4CC73);
  static const cream = Color(0xFFEEEEE5);
  static const sheet = Color(0xFFF4F2EA); // app background
  static const paper = Color(0xFFFBFAF6);
  static const crimson = Color(0xFFEA3451); // tiny accents only
  static const ink = Color(0xFF1B1B1B); // article text
  static const muted = Color(0xFF53656D);
  static const tabGrey = Color(0xFF6B7B81);
  static const line = Color(0xFFE6E4D8);
  static const lineSoft = Color(0xFFE6E3D6);
  static const track = Color(0xFFECE9DD);
  static const olive = Color(0xFF8A7F2E);
  static const green = Color(0xFF2E8B57);
  static const veil = Color(0xFF0A1C25); // rgba(10, 28, 37, x) photo veils
}

class SoiFonts {
  static const display = 'CitaPro';
  static const body = 'Jakarta';
}

/// Short helpers for the text styles the CSS uses ("font: 700 22px/1.2 Cita Pro").
TextStyle cita(double size, {FontWeight w = FontWeight.w400, double? h, Color? c, FontStyle? style, double? ls}) =>
    TextStyle(fontFamily: SoiFonts.display, fontSize: size, fontWeight: w, height: h, color: c, fontStyle: style, letterSpacing: ls);

TextStyle jakarta(double size, {FontWeight w = FontWeight.w400, double? h, Color? c, double? ls, FontStyle? style}) =>
    TextStyle(fontFamily: SoiFonts.body, fontSize: size, fontWeight: w, height: h, color: c, letterSpacing: ls, fontStyle: style);

/// Uppercase kicker with letter-spacing given in em, as the CSS does.
TextStyle kicker(double size, {FontWeight w = FontWeight.w800, double em = .12, Color c = SoiColors.gold}) => jakarta(size, w: w, c: c, ls: size * em);

ThemeData soiTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: SoiFonts.body,
    scaffoldBackgroundColor: SoiColors.sheet,
    colorScheme: ColorScheme.fromSeed(seedColor: SoiColors.teal, primary: SoiColors.teal, secondary: SoiColors.gold, surface: SoiColors.sheet),
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: SoiColors.tealDark, displayColor: SoiColors.tealDark, fontFamily: SoiFonts.body),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SoiColors.tealDark,
      contentTextStyle: jakarta(14, w: FontWeight.w600, c: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
    ),
  );
}
