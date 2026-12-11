import 'package:flutter/material.dart';

abstract final class QuantTheme {
  static const background = Color.fromARGB(255, 10, 18, 30);
  static const surface = Color.fromARGB(255, 19, 32, 49);
  static const raised = Color.fromARGB(255, 25, 42, 61);
  static const line = Color.fromARGB(255, 43, 65, 85);
  static const cyan = Color.fromARGB(255, 67, 211, 218);
  static const amber = Color.fromARGB(255, 243, 192, 91);
  static const muted = Color.fromARGB(255, 157, 177, 195);

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final button = ElevatedButton.styleFrom(
      backgroundColor: amber,
      foregroundColor: background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
    );
    return base.copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: cyan,
        secondary: amber,
        surface: surface,
        onSurface: Color.fromARGB(255, 233, 241, 248),
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Segoe UI',
        bodyColor: const Color.fromARGB(255, 221, 233, 243),
        displayColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.copyWith(side: const BorderSide(color: line)),
      ),
      dividerColor: line,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 82,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cyan,
        unselectedLabelColor: muted,
        dividerColor: line,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: raised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        labelStyle: const TextStyle(color: muted, fontSize: 13),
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
          borderSide: const BorderSide(color: cyan),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      filledButtonTheme: FilledButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cyan,
          side: const BorderSide(color: line),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          shape: shape,
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(raised),
        headingTextStyle: const TextStyle(
          color: muted,
          fontWeight: FontWeight.w700,
        ),
        dataTextStyle: const TextStyle(fontSize: 13, color: Colors.white),
        horizontalMargin: 20,
        columnSpacing: 28,
        dividerThickness: .5,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: raised,
        side: const BorderSide(color: line),
        labelStyle: const TextStyle(color: cyan, fontSize: 12),
      ),
      dialogTheme: DialogThemeData(backgroundColor: surface, shape: shape),
    );
  }
}
