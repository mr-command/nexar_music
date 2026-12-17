import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/components/page_shell.dart';
import 'package:nexar_app/components/song_tile.dart';
import 'package:nexar_app/features/library/views/pages/playlist_detail_screen.dart';
import 'package:nexar_app/sections/homescreen_header_widgets.dart';
import 'package:nexar_app/services/models.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:solar_icons/solar_icons.dart';

Color _onColor(Color color) =>
    color.computeLuminance() > 0.5 ? const Color(0xFF10150F) : Colors.white;

enum _PlaylistTab { playlists, upNext }

Future<String?> showPlaylistNameDialog(
  BuildContext context,
  DesignSystem design, {
  required String title,
  String initial = '',
  String actionLabel = 'Create',
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: design.menuColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: design.headingStyle.copyWith(fontSize: 20)),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          style: design.titleStyle.copyWith(fontWeight: FontWeight.w500),
          cursorColor: design.accent,
          decoration: InputDecoration(
            hintText: 'Playlist name',
            hintStyle: design.subtitleStyle,
            filled: true,
            fillColor: design.controlBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
          onSubmitted: (value) {
            final trimmed = value.trim();
            if (trimmed.isNotEmpty) Navigator.of(dialogContext).pop(trimmed);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Cancel',
              style: design.subtitleStyle.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isNotEmpty) Navigator.of(dialogContext).pop(trimmed);
            },
            style: FilledButton.styleFrom(
              backgroundColor: design.accent,
              foregroundColor: _onColor(design.accent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              actionLabel,
              style: design.subtitleStyle.copyWith(
                color: _onColor(design.accent),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class PlaylistScreen extends ConsumerStatefulWidget {
  const PlaylistScreen({super.key});

  @override
  ConsumerState<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends ConsumerState<PlaylistScreen> {
  _PlaylistTab _tab = _PlaylistTab.playlists;

  Future<void> _createPlaylist() async {
    final design = ref.read(activeDesignProvider);
    final name = await showPlaylistNameDialog(
      context,
      design,
      title: 'New playlist',
      actionLabel: 'Create',
    );
    if (name == null || !mounted) return;
    await ref.read(userPlaylistsProvider.notifier).create(name);
  }

  @override
  Widget build(BuildContext context) {
    final design = ref.watch(activeDesignProvider);
    final playlists = ref.watch(userPlaylistsProvider);
    final queue = ref.watch(queueSongsProvider);

    final Widget content = switch (_tab) {
      _PlaylistTab.playlists => _PlaylistsTab(
          playlists: playlists,
          onCreate: _createPlaylist,
        ),
      _PlaylistTab.upNext => queue.isEmpty
          ? const _EmptyPlaylist(
              icon: SolarIconsOutline.playlist,
              title: "Queue is empty",
              message: "Pick a song from Home or Search to start playback.",
            )
          : _SongList(tabLabel: "Up next", songs: queue, showPlayAll: false),
    };

    final horizontal = pageHorizontalPadding(context);
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Playlist", style: design.headingStyle),
                const SizedBox(height: 8),
                Text(
                  "Your playlists and current queue",
                  style: design.subtitleStyle,
                ),
                const SizedBox(height: 16),
                _PlaylistTabBar(
                  tab: _tab,
                  design: design,
                  onChanged: (tab) => setState(() => _tab = tab),
                  ref: ref,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _PlaylistTabBar extends StatelessWidget {
  const _PlaylistTabBar({
    required this.tab,
    required this.design,
    required this.onChanged,
    required this.ref,
  });

  final _PlaylistTab tab;
  final DesignSystem design;
  final ValueChanged<_PlaylistTab> onChanged;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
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
          final itemWidth = (constraints.maxWidth - 8) / 2;
          return SizedBox(
            height: 44,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutBack,
                  left: tab.index * (itemWidth + 8),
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
                        'Playlists',
                        tab == _PlaylistTab.playlists,
                        () => onChanged(_PlaylistTab.playlists),
                        ref,
                        SolarIconsOutline.playlist,
                        activeIcon: SolarIconsBold.playlist,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: filterChip(
                        'Up next',
                        tab == _PlaylistTab.upNext,
                        () => onChanged(_PlaylistTab.upNext),
                        ref,
                        SolarIconsOutline.playCircle,
                        activeIcon: SolarIconsBold.playCircle,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PlaylistsTab extends ConsumerWidget {
  const _PlaylistsTab({required this.playlists, required this.onCreate});

  final List<UserPlaylist> playlists;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    if (playlists.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 120),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                SolarIconsOutline.playlist,
                size: 52,
                color: design.textSecondary,
              ),
              const SizedBox(height: 14),
              Text(
                "No playlists yet",
                textAlign: TextAlign.center,
                style: design.headingStyle,
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  "Create a playlist and add songs from your library.",
                  textAlign: TextAlign.center,
                  style: design.subtitleStyle,
                ),
              ),
              const SizedBox(height: 18),
              _NewPlaylistButton(design: design, onTap: onCreate),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pageHorizontalPadding(context), 0, pageHorizontalPadding(context), 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  "${playlists.length} ${playlists.length == 1 ? "playlist" : "playlists"}",
                  style: design.subtitleStyle,
                ),
              ),
              _NewPlaylistButton(design: design, onTap: onCreate),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(pageHorizontalPadding(context), 4, pageHorizontalPadding(context), 180),
            itemCount: playlists.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) =>
                _PlaylistCard(playlist: playlists[index]),
          ),
        ),
      ],
    );
  }
}

class _NewPlaylistButton extends ConsumerWidget {
  const _NewPlaylistButton({required this.design, required this.onTap});

  final DesignSystem design;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foreground = _onColor(design.accent);
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(Icons.add_rounded, size: 18, color: foreground),
      label: Text(
        "New playlist",
        style: design.subtitleStyle.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: design.accent,
        foregroundColor: foreground,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _PlaylistCard extends ConsumerWidget {
  const _PlaylistCard({required this.playlist});

  final UserPlaylist playlist;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final design = ref.read(activeDesignProvider);
    final name = await showPlaylistNameDialog(
      context,
      design,
      title: 'Rename playlist',
      initial: playlist.name,
      actionLabel: 'Save',
    );
    if (name == null) return;
    await ref.read(userPlaylistsProvider.notifier).rename(playlist.id, name);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final design = ref.read(activeDesignProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: design.menuColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete playlist?', style: design.headingStyle.copyWith(fontSize: 20)),
        content: Text(
          '"${playlist.name}" will be removed. Your songs stay in the library.',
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
    if (confirmed != true) return;
    await ref.read(userPlaylistsProvider.notifier).delete(playlist.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    final count = playlist.paths.length;
    return Material(
      color: design.controlBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: design.accent.withAlpha(36),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  SolarIconsBold.playlist,
                  size: 22,
                  color: design.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: design.titleStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "$count ${count == 1 ? "song" : "songs"}",
                      style: design.subtitleStyle.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: design.textSecondary,
                ),
                color: design.menuColor,
                onSelected: (value) {
                  if (value == 'rename') _rename(context, ref);
                  if (value == 'delete') _delete(context, ref);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text('Rename', style: design.titleStyle),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: design.titleStyle),
                  ),
                ],
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: design.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SongList extends ConsumerWidget {
  const _SongList({
    required this.tabLabel,
    required this.songs,
    this.showPlayAll = true,
  });

  final String tabLabel;
  final List<Song> songs;
  final bool showPlayAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pageHorizontalPadding(context), 0, pageHorizontalPadding(context), 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  "$tabLabel · ${songs.length} ${songs.length == 1 ? "track" : "tracks"}",
                  style: design.subtitleStyle,
                ),
              ),
              if (showPlayAll) _PlayAllButton(design: design, songs: songs),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 4, bottom: 180),
            itemCount: songs.length,
            itemBuilder: (context, index) =>
                SongTile(queue: songs, index: index),
          ),
        ),
      ],
    );
  }
}

class _PlayAllButton extends ConsumerWidget {
  const _PlayAllButton({required this.design, required this.songs});

  final DesignSystem design;
  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foreground = _onColor(design.accent);
    return FilledButton.icon(
      onPressed: () => ref.read(audioServiceProvider).playQueue(songs),
      icon: Icon(Icons.play_arrow_rounded, size: 18, color: foreground),
      label: Text(
        "Play all",
        style: design.subtitleStyle.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: design.accent,
        foregroundColor: foreground,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _EmptyPlaylist extends ConsumerWidget {
  const _EmptyPlaylist({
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
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: design.textSecondary),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: design.headingStyle),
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
