import 'package:material_ui/material_ui.dart';

const paper = Color(0xFFFAF9F6);
const ink = Color(0xFF1A1A1A);

/// The floor of the room, which runs on under the buttons.
const floor = Color(0xFFF1EFEA);
const grey = Color(0xFF66635E);
const hairline = Color(0xFFCFCCC5);

/// The one colour in the app: a very quiet blush.
const accent = Color(0xFFD9A9A3);
const accentSoft = Color(0xFFF0DAD6);

/// The companion's bows and cheeks.
const bowPink = Color(0xFFE9A9B0);

const _font = 'KleeOne';

ThemeData appTheme() {
  const pill = StadiumBorder();
  final base = ThemeData(
    fontFamily: _font,
    scaffoldBackgroundColor: paper,
    colorScheme: const ColorScheme.light(
      primary: ink,
      onPrimary: paper,
      secondary: accent,
      onSecondary: ink,
      surface: paper,
      onSurface: ink,
      onSurfaceVariant: grey,
      outline: ink,
      outlineVariant: hairline,
      error: Color(0xFF8C3B3B),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(
          titleLarge: const TextStyle(fontFamily: _font, fontSize: 22, fontWeight: FontWeight.w600, color: ink),
          titleMedium: const TextStyle(fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w600, color: ink),
          bodyLarge: const TextStyle(fontFamily: _font, fontSize: 17, color: ink),
          bodyMedium: const TextStyle(fontFamily: _font, fontSize: 16, color: ink),
          bodySmall: const TextStyle(fontFamily: _font, fontSize: 14.5, color: grey),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: _font, fontSize: 24, fontWeight: FontWeight.w600, color: ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontFamily: _font, fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 48),
        side: const BorderSide(color: ink, width: 1.6),
        textStyle: const TextStyle(fontFamily: _font, fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: pill,
      side: BorderSide(color: ink, width: 1.3),
      backgroundColor: paper,
      selectedColor: ink,
      showCheckmark: false,
      labelStyle: TextStyle(fontFamily: _font, fontSize: 15, color: ink),
      secondaryLabelStyle: TextStyle(fontFamily: _font, fontSize: 15, color: paper),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: paper,
      foregroundColor: ink,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: CircleBorder(side: BorderSide(color: ink, width: 2)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      hintStyle: TextStyle(color: grey),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: ink, width: 1.4)),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: ink, width: 2.4)),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: ink, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: hairline, thickness: 1),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: TextStyle(fontFamily: _font, fontSize: 16, color: paper),
      actionTextColor: accentSoft,
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: const WidgetStatePropertyAll(ink),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? ink : paper),
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accentSoft : ink),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: ink,
      inactiveTrackColor: hairline,
      thumbColor: ink,
      trackHeight: 3,
    ),
  );
}
