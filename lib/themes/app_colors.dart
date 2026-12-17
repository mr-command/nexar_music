import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/services/providers.dart';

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

void switchAppTheme(
  BuildContext context,
  WidgetRef ref,
  AppStyle style, {
  Offset? offset,
  Duration delay = Duration.zero,
}) {
  if (ref.read(themeProvider) == style) return;

  if (delay > Duration.zero) {
    Future<void>.delayed(delay, () {
      if (!context.mounted) return;
      switchAppTheme(context, ref, style, offset: offset);
    });
    return;
  }

  final model = ThemeModelInheritedNotifier.of(context);

  if (model.controller.isAnimating) return;

  void applyStyle() {
    model.removeListener(applyStyle);
    if (!context.mounted) return;
    ref.read(themeProvider.notifier).state = style;
  }

  model.addListener(applyStyle);

  PremiumThemeSwitchingArea.changeTheme(
    context,
    theme: buildAppTheme(
      designForStyle(style, accent: ref.read(accentColorProvider)),
    ),
    offset: offset,
  );
}

