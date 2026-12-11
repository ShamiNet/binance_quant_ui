import 'package:flutter/material.dart';

abstract final class QuantTheme {
  // Core Institutional Dark Palette (Backward-compatible tokens)
  static const background = Color(0xFF070B14);
  static const surface = Color(0xFF0E1624);
  static const raised = Color(0xFF152236);
  static const line = Color(0xFF22344D);
  static const cyan = Color(0xFF2CE6E2);
  static const amber = Color(0xFFF5B942);
  static const muted = Color(0xFF8EA4BE);

  // Extended Semantic & Glassmorphism Tokens
  static const surfaceGlass = Color(0xFF111C2E);
  static const emerald = Color(0xFF00E676);
  static const crimson = Color(0xFFFF4D6A);
  static const violet = Color(0xFF9D7BFF);
  static const textPrimary = Color(0xFFEAF2FA);
  static const textSecondary = Color(0xFFBDD0E4);

  /// نمط أرقام متساوية العرض لمنع اهتزاز الأسعار والنسب أثناء التحديث اللحظي
  static TextStyle tabularNumberStyle({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// زخرفة موحدة للبطاقات الزجاجية الداكنة ذات الحواف المضيئة
  static BoxDecoration glassCardDecoration({
    Color? borderColor,
    Color? fillColor,
    double radius = 14,
    bool glow = false,
  }) {
    final effectiveBorder = borderColor ?? line;
    return BoxDecoration(
      color: fillColor ?? surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: effectiveBorder, width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
        if (glow)
          BoxShadow(
            color: effectiveBorder.withValues(alpha: 0.14),
            blurRadius: 18,
            spreadRadius: 1,
          ),
      ],
    );
  }

  /// زخرفة موحدة لشارات الحالة (Badges & Pills)
  static BoxDecoration pillBadgeDecoration(
    Color accent, {
    double radius = 20,
    double fillAlpha = 0.12,
    double borderAlpha = 0.42,
  }) {
    return BoxDecoration(
      color: accent.withValues(alpha: fillAlpha),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: accent.withValues(alpha: borderAlpha)),
    );
  }

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final button = ElevatedButton.styleFrom(
      backgroundColor: amber,
      foregroundColor: const Color(0xFF070B14),
      disabledBackgroundColor: raised,
      disabledForegroundColor: muted,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        letterSpacing: 0.2,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: cyan,
        secondary: amber,
        tertiary: emerald,
        error: crimson,
        surface: surface,
        onSurface: textPrimary,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Segoe UI',
        bodyColor: textSecondary,
        displayColor: textPrimary,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.copyWith(side: const BorderSide(color: line)),
      ),
      dividerColor: line,
      dividerTheme: const DividerThemeData(
        color: line,
        thickness: 1,
        space: 24,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 76,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cyan,
        unselectedLabelColor: muted,
        dividerColor: line,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: raised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: cyan.withValues(alpha: 0.45)),
          boxShadow: [
            BoxShadow(
              color: cyan.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        hoverColor: raised.withValues(alpha: 0.45),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: const TextStyle(color: muted, fontSize: 13),
        hintStyle: TextStyle(color: muted.withValues(alpha: 0.65), fontSize: 12.5),
        prefixIconColor: muted,
        suffixIconColor: muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: cyan, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      filledButtonTheme: FilledButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cyan,
          backgroundColor: raised.withValues(alpha: 0.35),
          side: BorderSide(color: cyan.withValues(alpha: 0.35)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return background;
          return muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return cyan;
          return raised;
        }),
        trackOutlineColor: WidgetStateProperty.all(line),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: cyan,
        inactiveTrackColor: raised,
        thumbColor: amber,
        overlayColor: cyan.withValues(alpha: 0.16),
        valueIndicatorColor: raised,
        valueIndicatorTextStyle: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(line.withValues(alpha: 0.85)),
        trackColor: WidgetStateProperty.all(background.withValues(alpha: 0.4)),
        radius: const Radius.circular(8),
        thickness: WidgetStateProperty.all(7),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(raised),
        headingTextStyle: const TextStyle(
          color: muted,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
        dataTextStyle: const TextStyle(
          fontSize: 13,
          color: textPrimary,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        horizontalMargin: 18,
        columnSpacing: 24,
        dividerThickness: 0.6,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: raised,
        side: const BorderSide(color: line),
        labelStyle: const TextStyle(color: cyan, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: shape.copyWith(side: const BorderSide(color: line)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: raised,
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: line),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}