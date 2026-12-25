import 'package:flutter/material.dart';

const purple = Color(0xff6840b8);
const menuItemHeight = 45.0;
const titleStyle = TextStyle(
  fontFamily: 'PuHui',
  fontSize: 13,
  fontWeight: FontWeight.w600,
  height: 1.4,
  letterSpacing: 0.1,
);

ThemeData sharerTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: purple, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xffcfb8ff) : purple,
        onPrimary: dark ? const Color(0xff341665) : Colors.white,
        surface: dark ? const Color(0xff292335) : const Color(0xfffdfaff),
        onSurface: dark ? const Color(0xfff6efff) : const Color(0xff1d1b20),
        onSurfaceVariant: dark
            ? const Color(0xffcbc2db)
            : const Color(0xff514960),
        outlineVariant: dark
            ? const Color(0xff453c56)
            : const Color(0xffe2d9ef),
        surfaceContainerHighest: dark
            ? const Color(0xff1d1728)
            : const Color(0xfff0eaf8),
      );
  OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: side,
  );

  return ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    colorScheme: scheme,
    fontFamily: 'PuHui',
    scaffoldBackgroundColor: dark
        ? const Color(0xff1b1625)
        : const Color(0xfff3eefb),
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    listTileTheme: const ListTileThemeData(
      mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.basic),
    ),
    switchTheme: const SwitchThemeData(
      mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.basic),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      isDense: true,
      hintStyle: TextStyle(
        fontFamily: 'PuHui',
        color: scheme.onSurfaceVariant.withAlpha(180),
        fontSize: 13,
      ),
      border: border(BorderSide.none),
      focusedBorder: border(BorderSide(color: scheme.primary, width: 1.5)),
      errorBorder: border(BorderSide(color: scheme.error)),
    ),
    textButtonTheme: const TextButtonThemeData(
      style: ButtonStyle(textStyle: WidgetStatePropertyAll(titleStyle)),
    ),
    filledButtonTheme: const FilledButtonThemeData(
      style: ButtonStyle(textStyle: WidgetStatePropertyAll(titleStyle)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 320,
    ),
  );
}
