import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';
import 'type.dart';

abstract final class CcTheme {
  static ThemeData light() => _build(CcColors.light, Brightness.light);
  static ThemeData dark() => _build(CcColors.dark, Brightness.dark);

  static ThemeData _build(CcColors c, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: b == Brightness.light ? Brand.navy : Brand.carolinaOnDark,
      onPrimary: b == Brightness.light ? Colors.white : Brand.nightGround,
      secondary: c.accent,
      onSecondary: Brand.navy,
      error: c.warning,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      surfaceContainerLowest: c.ground,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.raised,
      surfaceContainerHighest: c.raised,
      outline: c.line,
      outlineVariant: c.line,
    );
    final text = CcType.textTheme(c.ink, c.inkMuted);

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: CcType.family,
      textTheme: text,
      scaffoldBackgroundColor: c.ground,
      canvasColor: c.ground,
      dividerColor: c.line,
      splashFactory: InkSparkle.splashFactory,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.ground,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: CcType.title.copyWith(color: c.ink),
        systemOverlayStyle: b == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.mdAll,
          side: BorderSide(color: c.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          shape: const RoundedRectangleBorder(borderRadius: Corners.mdAll),
          textStyle: CcType.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: c.line, width: 1.5),
          shape: const RoundedRectangleBorder(borderRadius: Corners.mdAll),
          textStyle: CcType.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accentText,
          textStyle: CcType.button,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.raised,
        selectedColor: c.ink,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: CcType.caption.copyWith(color: c.ink),
        secondaryLabelStyle: CcType.caption.copyWith(color: c.surface),
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.raised,
        hintStyle: CcType.body.copyWith(color: c.inkFaint),
        border: const OutlineInputBorder(
          borderRadius: Corners.mdAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: Corners.mdAll,
          borderSide: BorderSide(color: c.accent, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.line,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Corners.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: b == Brightness.light ? Brand.navy : c.raised,
        contentTextStyle: CcType.callout.copyWith(color: Colors.white),
        actionTextColor: Brand.carolinaOnDark,
        shape: const RoundedRectangleBorder(borderRadius: Corners.smAll),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : c.raised,
        ),
        thumbColor: WidgetStatePropertyAll(
          b == Brightness.light ? Colors.white : c.ink,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(CcType.caption),
          side: WidgetStatePropertyAll(BorderSide(color: c.line)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? scheme.primary : null,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? scheme.onPrimary : c.ink,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? scheme.onPrimary : c.ink,
          ),
        ),
      ),
    );
  }
}
