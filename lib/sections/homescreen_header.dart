// ---------------------------------------------------------------------------
// Header (search + filters + theme switcher)
// ---------------------------------------------------------------------------

import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/animated_widgets.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/features/library/viewmodel/lib_providers.dart';
import 'package:nexar_app/sections/homescreen_header_widgets.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:nexar_app/themes/app_colors.dart';
import 'package:solar_icons/solar_icons.dart';

enum _HeaderMenuAction { light, dark, refresh, sort }

/// The popup route fades out over this long; acting after it prevents the
/// closing menu from being baked into the theme-reveal screenshot.
const Duration _menuCloseDelay = Duration(milliseconds: 300);

class Header extends ConsumerStatefulWidget {
  const Header({super.key, required this.compact, required this.songCount, required this.pageName});

  final bool compact;
  final int songCount;
  final String pageName;

  @override
  ConsumerState<Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<Header> {
  late final TextEditingController _searchController;
  final GlobalKey _moreButtonKey = GlobalKey();

  Future<void> _openSortMenu(DesignSystem design) async {
    final button = _moreButtonKey.currentContext?.findRenderObject();
    final overlay =
        Overlay.of(context, rootOverlay: true).context.findRenderObject();
    if (button is! RenderBox || overlay is! RenderBox) return;

    final topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight = button.localToGlobal(
      button.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );

    final action = await showMenu<SortMenuAction>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(topLeft, bottomRight),
        Offset.zero & overlay.size,
      ),
      color: design.menuColor,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      items: buildSortMenuItems(design, ref.read(sortProvider)),
    );

    if (!mounted || action == null) return;
    applySortMenuAction(ref, action);
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(searchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = ref.watch(activeDesignProvider);
    final homeTab = ref.watch(homeTabProvider);
    final compact = widget.compact;
    final songCount = widget.songCount;
    final pageName = widget.pageName;
    final appStyle = ref.watch(themeProvider);
    final scanActive = ref.watch(
      libraryControllerProvider.select((state) => state.isBusy),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 16 : 24, 16, compact ? 16 : 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            // spacing: 20,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              
              // const SizedBox(width: 12),
              Text(pageName, style: design.headingStyle,),
              // SizedBox(width: 20,),
              // SizedBox(width: MediaQuery.widthOf(context) * 0.1),

              // Expanded(
              //   child: Text(
              //     '$songCount tracks',
              //     style: design.subtitleStyle,
              //     maxLines: 1,
              //     overflow: TextOverflow.ellipsis,
              //   ),
              // ),
              // if (scanActive)
              //   Padding(
              //     padding: const EdgeInsets.only(right: 4),
              //     child: SizedBox.square(
              //       dimension: 16,
              //       child: CircularProgressIndicator(
              //         strokeWidth: 2,
              //         color: design.accent,
              //       ),
              //     ),
              //   ),

              AnimatedSearchBar(
                hintText: 'Search songs...',
                width: MediaQuery.widthOf(context) * 0.48,
                
                onChanged: (query) {
                  ref.read(searchQueryProvider.notifier).state = query;
                },
              ),

              ThemeSwitcher(
                clipper: const ThemeSwitcherCirclePlusClipper(),

                builder: (switcherContext) {
                  return PopupMenuButton<_HeaderMenuAction>(
                    key: _moreButtonKey,
                    tooltip: 'Menu',
                    borderRadius: BorderRadius.circular(16),
                    color: design.menuColor,
                    elevation: 0,
                    icon: const Icon(Icons.more_vert),

                    onSelected: (action) {
                      switch (action) {
                        case _HeaderMenuAction.light:
                          switchAppTheme(
                            switcherContext,
                            ref,
                            AppStyle.light,
                            delay: Duration(microseconds: 800),

                          );
                        case _HeaderMenuAction.dark:
                          switchAppTheme(
                            switcherContext,
                            ref,
                            AppStyle.dark,
                            delay: Duration(microseconds: 800),
                          );
                        case _HeaderMenuAction.refresh:
                          ref.read(libraryControllerProvider.notifier).refresh();
                        case _HeaderMenuAction.sort:
                          Future<void>.delayed(_menuCloseDelay, () {
                            if (!mounted) return;
                            _openSortMenu(design);
                          });
                      }
                    },

                    itemBuilder: (context) => [
                      if (appStyle == AppStyle.dark)
                        const PopupMenuItem(
                          value: _HeaderMenuAction.light,
                          child: Row(
                            children: [
                              Text('Light Mode'),
                              SizedBox(width: 40),
                              Icon(SolarIconsOutline.lightbulbBold),
                            ],
                          ),
                        ),

                      if (appStyle == AppStyle.light)
                        const PopupMenuItem(
                          value: _HeaderMenuAction.dark,
                          child: Row(
                            children: [
                              Text('Dark Mode'),
                              SizedBox(width: 40),
                              Icon(SolarIconsOutline.moonSleep),
                            ],
                          ),
                        ),

                      PopupMenuItem(
                        value: _HeaderMenuAction.refresh,
                        child: Row(
                          children: [
                            const Text('Refresh library'),
                            const Spacer(),
                            if (scanActive)
                              const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              Icon(
                                SolarIconsBroken.refresh,
                                color: design.textPrimary,
                              ),
                          ],
                        ),
                      ),

                      PopupMenuItem(
                        value: _HeaderMenuAction.sort,
                        child: Row(
                          children: [
                            const Text('Sort songs'),
                            const Spacer(),
                            Icon(
                              Icons.sort_rounded,
                              color: design.textPrimary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              )
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Everything You Love , in one place",style: design.subtitleStyle,),
              

            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              // Expanded(
              //   child: TextField(
              //     controller: _searchController,
              //     onChanged: (value) =>
              //         ref.read(searchQueryProvider.notifier).state = value,
              //     style: design.titleStyle,
              //     cursorColor: design.accent,
              //     decoration: InputDecoration(
              //       hintText: 'Search songs or anything else IDK ...',
              //       hintStyle: design.subtitleStyle,
              //       prefixIcon: Icon(
              //         LucideIcons.search,
              //         color: design.textSecondary,
              //       ),
              //       isDense: true,
              //       filled: true,
              //       fillColor: design.surfaceColor,
              //       border: OutlineInputBorder(
              //         borderRadius: BorderRadius.circular(16),
              //         borderSide: BorderSide.none,
              //       ),
              //       contentPadding: const EdgeInsets.symmetric(vertical: 14),
              //     ),
              //   ),
              // ),

              const SizedBox(width: 10),
              // IconButton.filledTonal(
              //   tooltip: 'Random Song',
              //   onPressed: songCount == 0
              //       ? null
              //       : () => ref
              //             .read(audioServiceProvider)
              //             .playQueue(
              //               ref.read(visibleSongsProvider),
              //               startIndex: Random().nextInt(songCount),
              //             ),
              //   style: IconButton.styleFrom(
              //     backgroundColor: design.controlBackground,
              //   ),
              //   icon: Icon(Icons.shuffle_rounded, color: design.textPrimary),
              // ),




            ],
          ),
          const SizedBox(height: 10),

          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: design.menuColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  blurRadius: 2,
                  color: design.textSecondary.withAlpha(20),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = (constraints.maxWidth - 16) / 3;

                return SizedBox(
                  height: 44,
                  child: Stack(
                    children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutBack,
                        left: homeTab.index * (itemWidth + 8),
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: design.accent.withAlpha(40),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: filterChip(
                              'All music',
                              homeTab == HomeTab.all,
                              () => ref.read(homeTabProvider.notifier).state =
                                  HomeTab.all,
                              ref,
                              SolarIconsOutline.musicNotes,
                              activeIcon: SolarIconsBold.musicNotes,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: filterChip(
                              'Favorites',
                              homeTab == HomeTab.favorites,
                              () => ref.read(homeTabProvider.notifier).state =
                                  HomeTab.favorites,
                              ref,
                              SolarIconsOutline.heartAngle,
                              activeIcon: SolarIconsBold.heartAngle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: filterChip(
                              'Recommended',
                              homeTab == HomeTab.recommended,
                              () => ref.read(homeTabProvider.notifier).state =
                                  HomeTab.recommended,
                              ref,
                              SolarIconsOutline.stars,
                              activeIcon: SolarIconsBold.stars,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

        ],
      ),
    );
  }
}
