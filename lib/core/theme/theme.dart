import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Palette officielle CongoTalent.
abstract final class Brand {
  static const navy = Color(0xFF102B50);
  static const green = Color(0xFF159447);

  /// Variante de fond pour les boutons : contraste AA avec du texte blanc.
  static const greenDeep = Color(0xFF11803D);
  static const gold = Color(0xFFF2B91B);
  static const red = Color(0xFFE33436);
  static const cloud = Color(0xFFF5F7FA);
  static const slate = Color(0xFF64748B);
}

@immutable
class CtColors extends ThemeExtension<CtColors> {
  const CtColors({
    required this.bg,
    required this.surface,
    required this.soft,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.accentSoft,
    required this.hero,
    required this.goldInk,
    required this.danger,
  });

  final Color bg, surface, soft, ink, muted, line, accent, accentSoft, hero, goldInk, danger;

  static const light = CtColors(
    bg: Brand.cloud,
    surface: Colors.white,
    soft: Color(0xFFEDF1F7),
    ink: Brand.navy,
    muted: Brand.slate,
    line: Color(0xFFE5EAF2),
    accent: Brand.greenDeep,
    accentSoft: Color(0xFFE6F4EC),
    hero: Brand.navy,
    goldInk: Color(0xFF8A6500),
    danger: Color(0xFFC92A2C),
  );

  static const dark = CtColors(
    bg: Color(0xFF09111F),
    surface: Color(0xFF111D31),
    soft: Color(0xFF1A2942),
    ink: Color(0xFFEDF2FA),
    muted: Color(0xFF93A4BD),
    line: Color(0xFF22324C),
    accent: Color(0xFF35C070),
    accentSoft: Color(0xFF12322A),
    hero: Color(0xFF14294A),
    goldInk: Color(0xFFF5C84C),
    danger: Color(0xFFFF7072),
  );

  @override
  CtColors copyWith() => this;

  @override
  CtColors lerp(CtColors? other, double t) => t < .5 || other == null ? this : other;
}

extension CtContext on BuildContext {
  CtColors get c => Theme.of(this).extension<CtColors>()!;
  TextTheme get t => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? CtColors.dark : CtColors.light;
  TextStyle style(double size, FontWeight w, {double? h, double ls = 0, Color? color}) =>
      TextStyle(
          fontFamily: 'Manrope',
          fontSize: size,
          fontWeight: w,
          height: h,
          letterSpacing: ls,
          color: color ?? c.ink);

  final text = TextTheme(
    displaySmall: style(32, FontWeight.w800, h: 1.15, ls: -.8),
    headlineMedium: style(26, FontWeight.w800, h: 1.2, ls: -.6),
    headlineSmall: style(21, FontWeight.w800, h: 1.25, ls: -.3),
    titleLarge: style(18, FontWeight.w700, h: 1.3, ls: -.2),
    titleMedium: style(15.5, FontWeight.w700, h: 1.35),
    titleSmall: style(13.5, FontWeight.w600, h: 1.35),
    bodyLarge: style(15.5, FontWeight.w400, h: 1.55),
    bodyMedium: style(14, FontWeight.w400, h: 1.5),
    bodySmall: style(12.5, FontWeight.w500, h: 1.4, color: c.muted),
    labelLarge: style(14.5, FontWeight.w700),
    labelMedium: style(12.5, FontWeight.w600),
    labelSmall: style(11.5, FontWeight.w600, color: c.muted),
  );

  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width));

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: Brand.navy, brightness: brightness).copyWith(
        primary: c.accent,
        onPrimary: dark ? const Color(0xFF06210F) : Colors.white,
        secondary: Brand.gold,
        surface: c.surface,
        onSurface: c.ink,
        error: c.danger),
    textTheme: text,
    extensions: [c],
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: c.line, space: 1, thickness: 1),
    iconTheme: IconThemeData(color: c.ink, size: 22),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
      systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: text.bodyMedium!.copyWith(color: c.muted),
      labelStyle: text.bodyMedium!.copyWith(color: c.muted),
      errorMaxLines: 3,
      enabledBorder: border(c.line),
      border: border(c.line),
      focusedBorder: border(c.accent, 1.6),
      errorBorder: border(c.danger),
      focusedErrorBorder: border(c.danger, 1.6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFEDF2FA) : Brand.navy,
      contentTextStyle: text.titleSmall!.copyWith(color: dark ? Brand.navy : Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: text.headlineSmall,
      contentTextStyle: text.bodyMedium,
    ),
    // Transitions de page : valeurs par défaut de material_ui (retour prédictif
    // sur Android, balayage sur iOS).
  );
}
