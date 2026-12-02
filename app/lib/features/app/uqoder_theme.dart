import 'package:material_ui/material_ui.dart';

abstract final class UqoderColors {
  static const background = Color(0xFF070A08);
  static const surface = Color(0xFF101510);
  static const surfaceRaised = Color(0xFF161D16);
  static const glass = Color(0xD9161D16);
  static const lime = Color(0xFFC9F35B);
  static const limeMuted = Color(0xFF94AE51);
  static const text = Color(0xFFEAF1E8);
  static const textMuted = Color(0xFF929F91);
  static const border = Color(0x35C9F35B);
  static const cyan = Color(0xFF7BDBCB);
  static const violet = Color(0xFFB6A2E3);
  static const error = Color(0xFFFF8F98);
}

ThemeData buildUqoderTheme() {
  const scheme = ColorScheme.dark(
    primary: UqoderColors.lime,
    onPrimary: Color(0xFF111608),
    secondary: UqoderColors.cyan,
    onSecondary: Color(0xFF071310),
    surface: UqoderColors.surface,
    onSurface: UqoderColors.text,
    surfaceContainerHighest: UqoderColors.surfaceRaised,
    onSurfaceVariant: UqoderColors.textMuted,
    error: UqoderColors.error,
    onError: Color(0xFF230408),
    errorContainer: Color(0xFF481920),
    onErrorContainer: UqoderColors.error,
    outline: UqoderColors.border,
  );

  final base = ThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: UqoderColors.background,
    fontFamily: 'sans-serif',
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: UqoderColors.text,
    ),
    dividerTheme: const DividerThemeData(
      color: UqoderColors.border,
      thickness: 1,
      space: 1,
    ),
    iconTheme: const IconThemeData(color: UqoderColors.textMuted, size: 18),
    inputDecorationTheme: const InputDecorationTheme(
      hintStyle: TextStyle(color: UqoderColors.textMuted),
      labelStyle: TextStyle(color: UqoderColors.textMuted),
      border: InputBorder.none,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: UqoderColors.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: UqoderColors.border),
      ),
      textStyle: const TextStyle(color: UqoderColors.text, fontSize: 12),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: UqoderColors.surface,
      selectedColor: const Color(0x25C9F35B),
      side: const BorderSide(color: UqoderColors.border),
      labelStyle: const TextStyle(color: UqoderColors.text),
      secondaryLabelStyle: const TextStyle(color: UqoderColors.lime),
      checkmarkColor: UqoderColors.lime,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: UqoderColors.lime,
      linearTrackColor: Color(0x15C9F35B),
      circularTrackColor: Color(0x15C9F35B),
    ),
  );
}
