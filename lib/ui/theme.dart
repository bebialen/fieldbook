import 'package:flutter/material.dart';

import '../visits/visit.dart';

const canvas = Color(0xFFF6F5EE);
const forest = Color(0xFF173D32);
const ink = Color(0xFF192420);
const muted = Color(0xFF52645A);
const sage = Color(0xFFD8E9B8);
const amber = Color(0xFFE9AC5C);
const warning = Color(0xFF82500E);
const success = Color(0xFF216347);
const error = Color(0xFFA62F35);
const outline = Color(0xFFDDE3D9);
const mist = Color(0xFFE8EEDF);
const paper = Colors.white;

ThemeData fieldTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: canvas,
    colorScheme: ColorScheme.fromSeed(seedColor: forest).copyWith(
      primary: forest,
      onPrimary: paper,
      surface: paper,
      onSurface: ink,
      onSurfaceVariant: muted,
      error: error,
      outline: outline,
    ),
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: forest,
            letterSpacing: -1.35,
          ),
          titleLarge: const TextStyle(
            fontSize: 23,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: forest,
            letterSpacing: -.7,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: ink,
            letterSpacing: -.2,
          ),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.45, color: ink),
          bodyMedium: const TextStyle(fontSize: 15, height: 1.45, color: muted),
          labelMedium: const TextStyle(
            fontSize: 13,
            height: 1.35,
            color: muted,
            fontWeight: FontWeight.w500,
          ),
        )
        .apply(fontFamily: 'Roboto'),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        overlayColor: sage,
        backgroundColor: forest,
        foregroundColor: paper,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: forest,
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: paper,
      prefixIconColor: muted,
      hintStyle: const TextStyle(
        color: Color(0xFF66766D),
        fontWeight: FontWeight.w400,
      ),
      contentPadding: const EdgeInsets.all(16),
      border: border(outline),
      enabledBorder: border(outline),
      focusedBorder: border(forest, 1.7),
      errorBorder: border(error),
      focusedErrorBorder: border(error, 1.7),
    ),
  );
}

extension OutcomeIcon on Outcome {
  IconData get icon => switch (this) {
    Outcome.successful => Icons.check_circle_outline_rounded,
    Outcome.followUp => Icons.schedule_rounded,
    Outcome.notInterested => Icons.remove_circle_outline_rounded,
  };
}

Duration motion(BuildContext context) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 190);

class Footer extends StatelessWidget {
  const Footer({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    // Keep the design margin in addition to Android's navigation inset.
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: child,
    ),
  );
}
