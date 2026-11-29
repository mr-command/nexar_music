
import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:nexar_app/themes/app_colors.dart';

class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(designProvider);

    return ThemeSwitcher(
      clipper: const ThemeSwitcherCirclePlusClipper(),
      builder: (context) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final model =
                ThemeModelInheritedNotifier.of(context);

            if (model.controller.isAnimating) return;

            final nextStyle = ref.read(themeProvider) == AppStyle.light
                ? AppStyle.dark
                : AppStyle.light;

            final nextDesign = nextStyle == AppStyle.dark
                ? const LiquidGlassDesign()
                : const NeumorphismDesign();

            // Update the design system.
            ref.read(themeProvider.notifier).state = nextStyle;

            // Run the circular theme reveal.
            PremiumThemeSwitchingArea.changeTheme(
              context,
              theme: buildAppTheme(nextDesign),
              offset: details.localPosition,
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(
              design is LiquidGlassDesign
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              color: design.accent,
            ),
          ),
        );
      },
    );
  }
}
