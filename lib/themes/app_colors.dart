import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/design_system.dart';



ThemeData buildAppTheme(DesignSystem design) {
  final isDark = design is LiquidGlassDesign;

  return ThemeData(
    useMaterial3: true,
    brightness: isDark ? Brightness.dark : Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: design.accent,
      brightness: isDark ? Brightness.dark : Brightness.light,
    ),
    scaffoldBackgroundColor: design.scaffoldBackground,
    dividerColor: design.dividerColor,
    fontFamilyFallback: const [
      'Segoe UI',
      'Ubuntu',
      'Roboto',
    ],
  );
}

