import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/full_player_view.dart';
import 'package:nexar_app/sections/sidenav.dart';
import 'package:nexar_app/services/providers.dart';

/// Shared responsive layout used by every main page: side navigation and the
/// now-playing panel on wide screens, plain content on compact screens.
class AppPageShell extends ConsumerWidget {
  const AppPageShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final showSideNav = width >= 760;
          final showPanel = width >= 1180;
          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.space): () =>
                  ref.read(audioServiceProvider).togglePlayPause(),
            },
            child: Focus(
              autofocus: true,
              child: showSideNav
                  ? Row(
                      children: [
                        SideNav(expanded: showPanel),
                        Expanded(child: child),
                        if (showPanel)
                          SizedBox(
                            width: 360,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                              child: Container(
                                color: design.hasBackdropImage
                                    ? null
                                    : design.surfaceColor,
                                child: const FullPlayerView(),
                              ),
                            ),
                          ),
                      ],
                    )
                  : child,
            ),
          );
        },
      ),
    );
  }
}

/// Horizontal page padding matching the Home header.
double pageHorizontalPadding(BuildContext context) {
  return MediaQuery.sizeOf(context).width >= 760 ? 24 : 16;
}
