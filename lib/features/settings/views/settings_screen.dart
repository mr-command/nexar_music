import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/components/page_shell.dart';
import 'package:nexar_app/features/library/viewmodel/lib_providers.dart';
import 'package:nexar_app/features/search/widgets/theme_preview.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:nexar_app/themes/app_colors.dart';

const _accentChoices = <Color>[
  Color(0xFFFF5D73),
  Color(0xFFFF9F1C),
  Color(0xFFFFC93C),
  Color(0xFF3DD68C),
  Color(0xFF2EC4B6),
  Color(0xFF4D96FF),
  Color(0xFF8E7CFF),
  Color(0xFFF15BB5),
];

Color _onColor(Color color) =>
    color.computeLuminance() > 0.5 ? const Color(0xFF10150F) : Colors.white;

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    final style = ref.watch(themeProvider);
    final accent = ref.watch(accentColorProvider);
    final thickness = ref.watch(seekBarThicknessProvider);
    final showThumb = ref.watch(seekBarThumbProvider);
    final showLabels = ref.watch(seekBarLabelsProvider);
    final barStyle = ref.watch(seekBarStyleProvider);
    final showExtra = ref.watch(showExtraProvider);

    final horizontal = pageHorizontalPadding(context);
    return AppPageShell(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 180),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Settings", style: design.headingStyle),
            const SizedBox(height: 8),
            Text(
              "Customize your personal behaviors",
              style: design.subtitleStyle,
            ),
            const SizedBox(height: 24),
            Text("Appearance", style: design.titleStyle),
            const SizedBox(height: 12),
            design.AppContainer(
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text("Theme", style: design.titleStyle),
                      ),
                      Text(
                        style == AppStyle.light ? "Light" : "Dark",
                        style: design.subtitleStyle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ThemeSwitcher(
                          clipper: const ThemeSwitcherCirclePlusClipper(),
                          builder: (switcherContext) => ThemePreview(
                            label: "Light",
                            dark: false,
                            accent: design.accent,
                            selected: style == AppStyle.light,
                            onTap: () => switchAppTheme(
                              switcherContext,
                              ref,
                              AppStyle.light,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ThemeSwitcher(
                          clipper: const ThemeSwitcherCirclePlusClipper(),
                          builder: (switcherContext) => ThemePreview(
                            label: "Dark",
                            dark: true,
                            accent: design.accent,
                            selected: style == AppStyle.dark,
                            onTap: () => switchAppTheme(
                              switcherContext,
                              ref,
                              AppStyle.dark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text("Accent color", style: design.titleStyle),
                ),
                if (accent != null)
                  GestureDetector(
                    onTap: () =>
                        ref.read(accentColorProvider.notifier).state = null,
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      "Reset",
                      style: design.subtitleStyle.copyWith(
                        color: design.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            design.AppContainer(
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final color in _accentChoices)
                    _AccentSwatch(
                      color: color,
                      selected: accent == color,
                      ringColor: design.textPrimary,
                      onTap: () =>
                          ref.read(accentColorProvider.notifier).state = color,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text("Music bar", style: design.titleStyle),
            const SizedBox(height: 12),
            design.AppContainer(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Bar style",
                          style: design.titleStyle.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        switch (barStyle) {
                          SeekBarStyle.line => 'Line',
                          SeekBarStyle.curved => 'Circle',
                          SeekBarStyle.wave => 'Wave',
                          SeekBarStyle.blocks => 'Blocks',
                        },
                        style: design.subtitleStyle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _StyleChip(
                        label: "Line",
                        icon: Icons.horizontal_rule_rounded,
                        selected: barStyle == SeekBarStyle.line,
                        design: design,
                        onTap: () =>
                            ref.read(seekBarStyleProvider.notifier).state =
                                SeekBarStyle.line,
                      ),
                      _StyleChip(
                        label: "Circle",
                        icon: Icons.speed_rounded,
                        selected: barStyle == SeekBarStyle.curved,
                        design: design,
                        onTap: () =>
                            ref.read(seekBarStyleProvider.notifier).state =
                                SeekBarStyle.curved,
                      ),
                      _StyleChip(
                        label: "Wave",
                        icon: Icons.waves_rounded,
                        selected: barStyle == SeekBarStyle.wave,
                        design: design,
                        onTap: () =>
                            ref.read(seekBarStyleProvider.notifier).state =
                                SeekBarStyle.wave,
                      ),
                      _StyleChip(
                        label: "Blocks",
                        icon: Icons.view_week_rounded,
                        selected: barStyle == SeekBarStyle.blocks,
                        design: design,
                        onTap: () =>
                            ref.read(seekBarStyleProvider.notifier).state =
                                SeekBarStyle.blocks,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _OptionSwitch(
                    label: "Show time labels",
                    value: showLabels,
                    design: design,
                    onChanged: (value) =>
                        ref.read(seekBarLabelsProvider.notifier).state = value,
                  ),
                  _OptionSwitch(
                    label: "Show seek thumb",
                    value: showThumb,
                    design: design,
                    onChanged: (value) =>
                        ref.read(seekBarThumbProvider.notifier).state = value,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Bar thickness",
                          style: design.titleStyle.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SegmentedButton<SeekBarThickness>(
                        segments: const [
                          ButtonSegment(
                            value: SeekBarThickness.thin,
                            label: Text('Thin'),
                          ),
                          ButtonSegment(
                            value: SeekBarThickness.normal,
                            label: Text('Normal'),
                          ),
                          ButtonSegment(
                            value: SeekBarThickness.thick,
                            label: Text('Thick'),
                          ),
                        ],
                        selected: {thickness},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) => ref
                            .read(seekBarThicknessProvider.notifier)
                            .state = selection.first,
                        style: SegmentedButton.styleFrom(
                          backgroundColor: design.controlBackground,
                          foregroundColor: design.textSecondary,
                          selectedBackgroundColor: design.accent,
                          selectedForegroundColor: _onColor(design.accent),
                          side: BorderSide(color: design.dividerColor),
                          textStyle: design.subtitleStyle.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text("Player", style: design.titleStyle),
            const SizedBox(height: 12),
            design.AppContainer(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Column(
                children: [
                  _OptionSwitch(
                    label: "Show extra controls",
                    value: showExtra,
                    design: design,
                    onChanged: (value) =>
                        ref.read(showExtraProvider.notifier).state = value,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StyleChip extends StatelessWidget {
  const _StyleChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.design,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final DesignSystem design;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? _onColor(design.accent) : design.textSecondary;
    return Material(
      color: selected ? design.accent : design.controlBackground,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              Text(
                label,
                style: design.subtitleStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionSwitch extends StatelessWidget {
  const _OptionSwitch({
    required this.label,
    required this.value,
    required this.design,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final DesignSystem design;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: design.titleStyle.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? _onColor(design.accent)
                : null,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? design.accent
                : design.controlBackground,
          ),
        ),
      ],
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.color,
    required this.selected,
    required this.ringColor,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final Color ringColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? ringColor : Colors.transparent,
            width: 3,
          ),
        ),
        child: selected
            ? Icon(
                Icons.check_rounded,
                size: 18,
                color: _onColor(color),
              )
            : null,
      ),
    );
  }
}
