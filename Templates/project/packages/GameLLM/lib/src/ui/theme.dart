import 'package:material_ui/material_ui.dart';

abstract final class LlmEditorialTheme {
  static const ink = Color(0xff171717),
      muted = Color(0xff606060),
      canvas = Color(0xfff5f5f5),
      panel = Color(0xffffffff),
      line = Color(0xff8c8c8c);

  static TextStyle heading(
    double size, {
    FontWeight weight = FontWeight.w900,
  }) => TextStyle(color: ink, fontWeight: weight, fontSize: size, height: 1.3);

  static ThemeData theme() {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
    );
    const border = OutlineInputBorder(borderSide: BorderSide(color: line));
    const buttonSize = Size(96, 48);
    final palette = ColorScheme.fromSeed(
      seedColor: ink,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      error: Colors.black,
      onError: Colors.white,
      errorContainer: const Color(0xffe8e8e8),
      onErrorContainer: ink,
      surfaceContainerHigh: const Color(0xfffafafa),
      primary: ink,
      onPrimary: Colors.white,
      onSurface: ink,
      surface: panel,
      outline: line,
      onSurfaceVariant: muted,
      outlineVariant: line,
    );
    return ThemeData(
      colorScheme: palette,
      scaffoldBackgroundColor: canvas,
      disabledColor: muted,
      dividerTheme: const DividerThemeData(color: line, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: shape,
          minimumSize: buttonSize,
          disabledBackgroundColor: muted,
          disabledForegroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape,
          minimumSize: buttonSize,
          disabledForegroundColor: muted,
          side: const BorderSide(color: ink),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(disabledForegroundColor: muted),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(disabledForegroundColor: muted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        errorStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
        errorBorder: border.copyWith(
          borderSide: const BorderSide(color: Colors.black, width: 2),
        ),
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: ink, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        floatingLabelStyle: const TextStyle(color: ink),
        hintStyle: const TextStyle(color: muted),
      ),
    );
  }
}
