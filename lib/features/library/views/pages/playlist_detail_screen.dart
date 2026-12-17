import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/page_shell.dart';
import 'package:nexar_app/components/song_tile.dart';
import 'package:nexar_app/features/library/viewmodel/lib_providers.dart';
import 'package:nexar_app/features/library/views/pages/playlist_screen.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:solar_icons/solar_icons.dart';

Color _onColor(Color color) =>
    color.computeLuminance() > 0.5 ? const Color(0xFF10150F) : Colors.white;

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  Future<void> _openAddSongs(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddSongsSheet(playlistId: playlistId),
    );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final design = ref.read(activeDesignProvider);
    final name = await showPlaylistNameDialog(
      context,
      design,
      title: 'Rename playlist',
      initial: currentName,
      actionLabel: 'Save',
    );
    if (name == null) return;
    await ref.read(userPlaylistsProvider.notifier).rename(playlistId, name);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String name) async {
    final design = ref.read(activeDesignProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: design.menuColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete playlist?',
          style: design.headingStyle.copyWith(fontSize: 20),
        ),
        content: Text(
          '"$name" will be removed. Your songs stay in the library.',
          style: design.subtitleStyle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: design.subtitleStyle.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: design.accent,
              foregroundColor: _onColor(design.accent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Delete',
              style: design.subtitleStyle.copyWith(
                color: _onColor(design.accent),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(userPlaylistsProvider.notifier).delete(playlistId);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    final playlist = ref.watch(playlistByIdProvider(playlistId));
    final songs = ref.watch(playlistSongsProvider(playlistId));

    return Scaffold(
      backgroundColor: design.scaffoldBackground,
      body: AppPageShell(
        child: playlist == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Playlist not found', style: design.headingStyle),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Go back',
                        style: design.subtitleStyle.copyWith(
                          color: design.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: design.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                playlist.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: design.headingStyle.copyWith(fontSize: 22),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "${songs.length} ${songs.length == 1 ? "song" : "songs"}",
                                style: design.subtitleStyle.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Rename',
                          onPressed: () =>
                              _rename(context, ref, playlist.name),
                          icon: Icon(
                            Icons.edit_rounded,
                            size: 20,
                            color: design.textSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: () =>
                              _delete(context, ref, playlist.name),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 21,
                            color: design.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(21, 12, 21, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: songs.isEmpty
                                ? null
                                : () => ref
                                      .read(audioServiceProvider)
                                      .playQueue(songs),
                            icon: Icon(
                              Icons.play_arrow_rounded,
                              size: 19,
                              color: _onColor(design.accent),
                            ),
                            label: Text(
                              'Play all',
                              style: design.subtitleStyle.copyWith(
                                color: _onColor(design.accent),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: design.accent,
                              disabledBackgroundColor:
                                  design.accent.withAlpha(90),
                              foregroundColor: _onColor(design.accent),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openAddSongs(context),
                            icon: Icon(
                              Icons.playlist_add_rounded,
                              size: 20,
                              color: design.textPrimary,
                            ),
                            label: Text(
                              'Add songs',
                              style: design.subtitleStyle.copyWith(
                                color: design.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: design.controlBackground,
                              side: BorderSide(color: design.dividerColor),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: songs.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(32, 16, 32, 60),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    SolarIconsOutline.playlist,
                                    size: 48,
                                    color: design.textSecondary,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No songs in this playlist',
                                    style: design.headingStyle.copyWith(
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tap "Add songs" to pick tracks from your library.',
                                    textAlign: TextAlign.center,
                                    style: design.subtitleStyle,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(
                              top: 4,
                              bottom: 40,
                            ),
                            itemCount: songs.length,
                            itemBuilder: (context, index) => SongTile(
                              queue: songs,
                              index: index,
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AddSongsSheet extends ConsumerStatefulWidget {
  const _AddSongsSheet({required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<_AddSongsSheet> createState() => _AddSongsSheetState();
}

class _AddSongsSheetState extends ConsumerState<_AddSongsSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = ref.watch(activeDesignProvider);
    final playlist = ref.watch(playlistByIdProvider(widget.playlistId));
    final paths = playlist?.paths ?? const <String>[];
    final library = ref.watch(libraryControllerProvider).songs;
    final query = _query.trim().toLowerCase();
    final songs = [
      for (final song in library)
        if (query.isEmpty ||
            song.title.toLowerCase().contains(query) ||
            song.artist.toLowerCase().contains(query) ||
            (song.album?.toLowerCase().contains(query) ?? false))
          song,
    ];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.78,
        decoration: BoxDecoration(
          color: design.menuColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: design.dividerColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add songs',
                      style: design.headingStyle.copyWith(fontSize: 20),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Done',
                      style: design.subtitleStyle.copyWith(
                        color: design.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 0, 21, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                style: design.titleStyle.copyWith(fontWeight: FontWeight.w500),
                cursorColor: design.accent,
                decoration: InputDecoration(
                  hintText: 'Search your library',
                  hintStyle: design.subtitleStyle,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: design.textSecondary,
                  ),
                  filled: true,
                  fillColor: design.controlBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            Expanded(
              child: songs.isEmpty
                  ? Center(
                      child: Text(
                        library.isEmpty
                            ? 'Your library is empty.'
                            : 'No songs match your search.',
                        style: design.subtitleStyle,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: songs.length,
                      itemBuilder: (context, index) {
                        final song = songs[index];
                        final added = paths.contains(song.path);
                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              final notifier = ref.read(
                                userPlaylistsProvider.notifier,
                              );
                              if (added) {
                                notifier.removeSong(
                                  widget.playlistId,
                                  song.path,
                                );
                              } else {
                                notifier.addSong(widget.playlistId, song.path);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 9,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: design.controlBackground,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      SolarIconsBold.musicNote,
                                      size: 19,
                                      color: design.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          song.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: design.titleStyle.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          song.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: design.subtitleStyle.copyWith(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    added
                                        ? Icons.check_circle_rounded
                                        : Icons.add_circle_outline_rounded,
                                    color: added
                                        ? design.accent
                                        : design.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
