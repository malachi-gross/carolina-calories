import 'package:flutter/material.dart';

/// Raw brand colours. Widgets never use these directly: they read the
/// theme-aware [CcColors] extension so light and dark both work.
abstract final class Brand {
  static const carolina = Color(0xFF4B9CD3); // signature, kcal
  static const navy = Color(0xFF13294B); // ink in light, surface in dark
  static const bellTower = Color(0xFF1F6AA5); // text-safe blue on light
  static const fog = Color(0xFFF3F6FA); // light ground
  static const nightGround = Color(0xFF0A1628);
  static const nightSurface = Color(0xFF12223A);
  static const nightRaised = Color(0xFF1C2E48);
  static const nightLine = Color(0xFF22354F);
  static const carolinaOnDark = Color(0xFF6CB4E4);

  static const brick = Color(0xFFB4502F); // protein
  static const pine = Color(0xFF2F6B4F); // carbs
  static const dogwood = Color(0xFFD77A98); // fat

  static const open = Color(0xFF2F8F5B);
  static const closingSoon = Color(0xFFD99A1E);
}

/// Theme-aware semantic colours.
@immutable
class CcColors extends ThemeExtension<CcColors> {
  const CcColors({
    required this.ground,
    required this.surface,
    required this.raised,
    required this.line,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.accent,
    required this.accentText,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.open,
    required this.closingSoon,
    required this.closed,
    required this.warning,
    required this.heroGround,
    required this.heroInk,
    required this.heroMuted,
  });

  /// Page background.
  final Color ground;

  /// Cards and sheets.
  final Color surface;

  /// Chips, inputs, pressed states.
  final Color raised;

  /// Hairlines and borders.
  final Color line;
  final Color ink;
  final Color inkMuted;
  final Color inkFaint;

  /// Carolina Blue for fills and highlights.
  final Color accent;

  /// Blue that passes contrast for text on [surface].
  final Color accentText;
  final Color kcal;
  final Color protein;
  final Color carbs;
  final Color fat;
  final Color open;
  final Color closingSoon;
  final Color closed;

  /// Allergen warnings. Brick, never alarm red.
  final Color warning;

  /// The navy band behind hero headers (stays navy in both themes).
  final Color heroGround;
  final Color heroInk;
  final Color heroMuted;

  static const light = CcColors(
    ground: Brand.fog,
    surface: Colors.white,
    raised: Color(0xFFE6ECF3),
    line: Color(0xFFDCE4EE),
    ink: Brand.navy,
    inkMuted: Color(0xFF4A5D78),
    inkFaint: Color(0xFF8FA3BC),
    accent: Brand.carolina,
    accentText: Brand.bellTower,
    kcal: Brand.carolina,
    protein: Brand.brick,
    carbs: Brand.pine,
    fat: Brand.dogwood,
    open: Brand.open,
    closingSoon: Brand.closingSoon,
    closed: Color(0xFF9DB6D0),
    warning: Color(0xFF9A3F22),
    heroGround: Brand.navy,
    heroInk: Color(0xFFEAF1F8),
    heroMuted: Color(0xFF9FB2C8),
  );

  static const dark = CcColors(
    ground: Brand.nightGround,
    surface: Brand.nightSurface,
    raised: Brand.nightRaised,
    line: Brand.nightLine,
    ink: Color(0xFFEAF1F8),
    inkMuted: Color(0xFF9FB2C8),
    inkFaint: Color(0xFF5C6B80),
    accent: Brand.carolina,
    accentText: Brand.carolinaOnDark,
    kcal: Brand.carolina,
    // Macro hues lift slightly on dark so they read on navy.
    protein: Color(0xFFE58A6A),
    carbs: Color(0xFF4F9C76),
    fat: Brand.dogwood,
    open: Color(0xFF3FAE70),
    closingSoon: Color(0xFFE5AE3C),
    closed: Color(0xFF3A5A80),
    warning: Color(0xFFE58A6A),
    heroGround: Color(0xFF0E2042),
    heroInk: Color(0xFFEAF1F8),
    heroMuted: Color(0xFF9FB2C8),
  );

  @override
  CcColors copyWith() => this;

  @override
  CcColors lerp(ThemeExtension<CcColors>? other, double t) {
    if (other is! CcColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return CcColors(
      ground: l(ground, other.ground),
      surface: l(surface, other.surface),
      raised: l(raised, other.raised),
      line: l(line, other.line),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      inkFaint: l(inkFaint, other.inkFaint),
      accent: l(accent, other.accent),
      accentText: l(accentText, other.accentText),
      kcal: l(kcal, other.kcal),
      protein: l(protein, other.protein),
      carbs: l(carbs, other.carbs),
      fat: l(fat, other.fat),
      open: l(open, other.open),
      closingSoon: l(closingSoon, other.closingSoon),
      closed: l(closed, other.closed),
      warning: l(warning, other.warning),
      heroGround: l(heroGround, other.heroGround),
      heroInk: l(heroInk, other.heroInk),
      heroMuted: l(heroMuted, other.heroMuted),
    );
  }
}

/// 4-pt spacing scale.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double xxxl = 40;

  /// Horizontal page gutter.
  static const double gutter = 20;
}

/// Three radii, nothing else.
abstract final class Corners {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 520);
  static const Curve standard = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// True when the person asked the system to reduce motion (iOS Reduce
  /// Motion, Android "Remove animations").
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or instant under Reduce Motion. Use for movement and growth; a
  /// plain fade may keep its time.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}

extension CcThemeX on BuildContext {
  CcColors get cc => Theme.of(this).extension<CcColors>()!;
  TextTheme get type => Theme.of(this).textTheme;
}
