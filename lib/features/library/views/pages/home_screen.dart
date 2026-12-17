import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/page_shell.dart';
import 'package:nexar_app/components/song_tile.dart';
import 'package:nexar_app/features/library/viewmodel/lib_providers.dart';
import 'package:nexar_app/sections/homescreen_header.dart';
import 'package:nexar_app/services/models.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:nexar_app/services/utils.dart';
import 'package:solar_icons/solar_icons.dart';

// ---------------------------------------------------------------------------
// Library list with all states (loading / error / empty / data)
// ---------------------------------------------------------------------------

class _LibraryView extends ConsumerWidget {
  const _LibraryView({required this.songs});

  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    final state = ref.watch(libraryControllerProvider);
    final homeTab = ref.watch(homeTabProvider);

    if (state.error != null && songs.isEmpty && !state.parsing) {
      return _Message(
        icon: SolarIconsOutline.bagMusic,
        title: 'Could not read your music folder',
        message: '${state.error}',
      );
    }
    if (state.scanning && songs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (songs.isEmpty) {
      if (homeTab == HomeTab.favorites) {
        return const _Message(
          icon: SolarIconsOutline.heart,
          title: 'No favorites yet',
          message: 'Tap the heart on any track to add it to your favorites.',
        );
      }
      if (homeTab == HomeTab.recommended && state.songs.isNotEmpty) {
        return const _Message(
          icon: SolarIconsOutline.stars,
          title: 'No recommendations match',
          message: 'Try a different search, or listen to more tracks first.',
        );
      }
      return _Message(
        icon: SolarIconsBold.musicLibrary,
        title: 'Your library is empty',
        message: 'Add audio files to ${musicDirectoryLabel()} and hit refresh.',
      );
    }

    return Column(
      children: [
        // Slim accent bar while background tags are still streaming in —
        // the list itself is already usable (placeholders fill instantly).
        if (state.parsing)
          SizedBox(
            height: 2,
            child: LinearProgressIndicator(
              color: design.accent,
              backgroundColor: design.dividerColor,
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 4, bottom: 110),
            itemCount: songs.length,
            itemBuilder: (context, index) =>
                SongTile(queue: songs, index: index),
          ),
        ),
      ],
    );
  }
}

class _Message extends ConsumerWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: design.textSecondary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: design.headingStyle,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: design.subtitleStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}






class SongScreen extends ConsumerWidget {
  const SongScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(recentPlayTrackerProvider);
    final visibleSongs = ref.watch(homeVisibleSongsProvider);
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return AppPageShell(
      child: Column(
        children: [
          Header(
            pageName: "Home",
            compact: !wide,
            songCount: visibleSongs.length,
          ),
          Expanded(child: _LibraryView(songs: visibleSongs)),
        ],
      ),
    );
  }
}