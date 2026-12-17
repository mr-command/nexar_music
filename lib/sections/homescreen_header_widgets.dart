import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:nexar_app/services/utils.dart';
import 'package:nexar_app/themes/app_colors.dart';

Widget filterChip(
  String label,
  bool selected,
  VoidCallback onTap,
  WidgetRef ref,
  IconData icon, {
  IconData? activeIcon,
}) {
  final design = ref.watch(activeDesignProvider);

  return Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: selected ? 1.2 : 1,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      selected ? (activeIcon ?? icon) : icon,
                      key: ValueKey(selected),
                      color: selected
                          ? design.accent
                          : design.textSecondary,
                      size: 17,
                    ),
                  ),
                ),

                const SizedBox(width: 7),

                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  style: design.subtitleStyle.copyWith(
                    color: selected
                        ? design.accent
                        : design.textSecondary,
                    fontWeight: selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ThemeMenu extends ConsumerWidget {
  const ThemeMenu({required this.design,required this.appStyle});

  final DesignSystem design;
  final AppStyle appStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appStyle = ref.watch(themeProvider);
    return ThemeSwitcher(
      clipper: const ThemeSwitcherCirclePlusClipper(),
      builder: (switcherContext) => PopupMenuButton<AppStyle>(
        tooltip: 'Appearance',
        surfaceTintColor: design.surfaceColor,
        icon: Icon(Icons.palette_outlined, color: design.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        position: PopupMenuPosition.under,
        color: design.menuColor,
        elevation: 6,
        style: IconButton.styleFrom(backgroundColor: design.controlBackground),
        onSelected: (style) {
          switchAppTheme(
            switcherContext,
            ref,
            style,
            delay: const Duration(milliseconds: 300),
          );
        },
        itemBuilder: (context) => [
        
        PopupMenuItem(
          value: AppStyle.light,
          child: Row(
            children: [
              appStyle == AppStyle.light? Icon(Icons.check_rounded,size: 18,
                  color: design.accent) : Icon(Icons.radio_button_off_outlined,size: 18,
                  color: design.textSecondary),
              SizedBox(width: 10,),
              Text('Light',style: TextStyle(color: appStyle == AppStyle.light? design.accent : design.textSecondary,),),
              SizedBox(width: 10,),
               
            ],
          ),
        ),
        PopupMenuItem(
          value: AppStyle.dark,
          child: Row(
            children: [
              appStyle == AppStyle.dark? Icon(Icons.check_rounded,size: 18,
                  color: design.accent) : Icon(Icons.radio_button_off_outlined,size: 18,
                  color: design.textSecondary),
              SizedBox(width: 10,),
              Text('Dark',style: TextStyle(color: appStyle == AppStyle.dark? design.accent : design.textSecondary,),),
              SizedBox(width: 10,),
               
            ],
          ),
        ),
        ],
      ),
    );
  }
}

/// A selection in the sort menu. Unlike a nullable [SortField], this lets
/// "Reverse order" be a real menu value instead of `null`, which the popup
/// machinery would treat as a dismissal.
class SortMenuAction {
  const SortMenuAction.field(SortField this.field) : reverse = false;
  const SortMenuAction.reverse() : field = null, reverse = true;

  final SortField? field;
  final bool reverse;
}

List<PopupMenuEntry<SortMenuAction>> buildSortMenuItems(
  DesignSystem design,
  SortSpec sort,
) {
  return [
    for (final field in SortField.values)
      PopupMenuItem(
        value: SortMenuAction.field(field),
        child: Row(
          children: [
            Icon(
              field == sort.field
                  ? Icons.check_rounded
                  : Icons.radio_button_unchecked,
              size: 18,
              color: field == sort.field ? design.accent : design.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                field.label,
                style: design.titleStyle.copyWith(
                  color: field == sort.field
                      ? design.accent
                      : design.textPrimary,
                ),
              ),
            ),
            if (field == sort.field)
              Icon(
                sort.ascending
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 16,
                color: design.accent,
              ),
          ],
        ),
      ),
    const PopupMenuDivider(),
    const PopupMenuItem(
      value: SortMenuAction.reverse(),
      child: ReverseOrderRow(),
    ),
  ];
}

void applySortMenuAction(WidgetRef ref, SortMenuAction action) {
  if (action.reverse) {
    ref.read(sortProvider.notifier).toggleDirection();
  } else {
    ref.read(sortProvider.notifier).setField(action.field!);
  }
}

/// Sort selector matching the app's visual language: pill-shaped trigger,
/// rounded frosted menu, accent checkmarks and a direction toggle.
class SortMenu extends ConsumerWidget {
  const SortMenu({super.key, required this.design});

  final DesignSystem design;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(sortProvider);
    return PopupMenuButton<SortMenuAction>(
      tooltip: 'Sort songs',
      color: design.menuColor,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      position: PopupMenuPosition.under,
      onSelected: (action) => applySortMenuAction(ref, action),
      itemBuilder: (context) => buildSortMenuItems(design, sort),
      style: IconButton.styleFrom(backgroundColor: Colors.transparent),
      icon: Icon(Icons.sort_rounded, color: design.textPrimary),
    );
  }
}

class ReverseOrderRow extends ConsumerWidget {
  const ReverseOrderRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    return Row(
      children: [
        Icon(Icons.swap_vert_rounded, size: 18, color: design.textSecondary),
        const SizedBox(width: 10),
        Text('Reverse order', style: design.subtitleStyle),
      ],
    );
  }
}
