import 'package:flutter/material.dart';

/// Archivo, one variable family. Headers and numerals use the width axis
/// (semi-expanded to expanded); body copy stays at normal width.
abstract final class CcType {
  static const family = 'Archivo';

  static TextStyle _s(
    double size, {
    required double weight,
    double width = 100,
    double height = 1.3,
    double tracking = 0,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: height,
      letterSpacing: tracking,
      fontWeight: _nearest(weight),
      fontVariations: [
        FontVariation('wght', weight),
        FontVariation('wdth', width),
      ],
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static FontWeight _nearest(double w) =>
      FontWeight.values[((w / 100).round() - 1).clamp(0, 8)];

  /// Big numerals: today's calories, weight.
  static final display = _s(
    60,
    weight: 850,
    width: 125,
    height: 0.95,
    tracking: -1.5,
    tabular: true,
  );

  /// Screen headlines: "Dinner at Chase until 8:00".
  static final headline = _s(28, weight: 800, width: 112, height: 1.1);

  /// Section and card titles.
  static final title = _s(20, weight: 750, width: 108, height: 1.2);

  /// Item names, list primaries.
  static final subtitle = _s(17, weight: 650, height: 1.3);

  static final body = _s(17, weight: 400, height: 1.45);
  static final callout = _s(15, weight: 400, height: 1.4);
  static final caption = _s(13, weight: 500, height: 1.35);

  /// Station names, overlines. Always set in caps by the caller.
  static final label = _s(12, weight: 700, width: 104, tracking: 1.6);

  static final button = _s(16, weight: 700, width: 106, height: 1.2);

  /// Inline numbers inside text (kcal on rows, macro chips).
  static final number = _s(15, weight: 750, width: 110, tabular: true);

  static TextTheme textTheme(Color ink, Color muted) {
    return TextTheme(
      displayLarge: display.copyWith(color: ink),
      headlineMedium: headline.copyWith(color: ink),
      titleLarge: title.copyWith(color: ink),
      titleMedium: subtitle.copyWith(color: ink),
      bodyLarge: body.copyWith(color: ink),
      bodyMedium: callout.copyWith(color: ink),
      bodySmall: caption.copyWith(color: muted),
      labelSmall: label.copyWith(color: muted),
      labelLarge: button.copyWith(color: ink),
      labelMedium: number.copyWith(color: ink),
    );
  }
}
