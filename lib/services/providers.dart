import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:media_kit/media_kit.dart';
import 'package:nexar_app/features/library/viewmodel/lib_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../components/design_system.dart';
import 'artwork_repository.dart';
import 'audio_handler.dart';
import 'audio_service.dart';
import 'models.dart';
import 'utils.dart';

// ---------------------------------------------------------------------------
// Design / theme
// ---------------------------------------------------------------------------

enum AppStyle { light, dark }

const AppStyle initialAppStyle = AppStyle.light;

final themeProvider = StateProvider<AppStyle>((ref) => initialAppStyle);

/// User-picked accent color. `null` means the theme's default accent.
final accentColorProvider = StateProvider<Color?>((ref) => null);

/// Thickness choices for the playback progress bar.
enum SeekBarThickness {
  thin(2),
  normal(3),
  thick(6);

  const SeekBarThickness(this.height);
  final double height;
}

/// Visual styles for the playback progress bar.
enum SeekBarStyle { line, curved, wave, blocks }

/// Progress-bar preferences shared by the mini player and full player.
final seekBarStyleProvider = StateProvider<SeekBarStyle>(
  (ref) => SeekBarStyle.line,
);
final seekBarThicknessProvider = StateProvider<SeekBarThickness>(
  (ref) => SeekBarThickness.normal,
);
final seekBarThumbProvider = StateProvider<bool>((ref) => true);
final seekBarLabelsProvider = StateProvider<bool>((ref) => true);

DesignSystem designForStyle(AppStyle style, {Color? accent}) {
  return switch (style) {
    AppStyle.light => NeumorphismDesign(accentOverride: accent),
    AppStyle.dark => LiquidGlassDesign(accentOverride: accent),
  };
}

final activeDesignProvider = Provider<DesignSystem>((ref) {
  return designForStyle(
    ref.watch(themeProvider),
    accent: ref.watch(accentColorProvider),
  );
});

// ---------------------------------------------------------------------------
// Audio engine
// ---------------------------------------------------------------------------

final playerProvider = Provider<Player>((ref) {
  final player = Player();
  ref.onDispose(player.dispose);
  return player;
});

/// Created once in main() before runApp so the media session is ready
/// before any playback can start.
final audioHandlerProvider = Provider<NexarAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden in main');
});

final audioServiceProvider = Provider<AudioService>(
  (ref) =>
      AudioService(ref.watch(playerProvider), ref.watch(audioHandlerProvider)),
);

/// Stream-backed playback state — can never drift out of sync with the
/// engine, even after auto-advance, track end or external changes.
final isPlayingProvider = StreamProvider<bool>(
  (ref) => ref.watch(playerProvider).stream.playing,
);

final positionProvider = StreamProvider<Duration>(
  (ref) => ref.watch(playerProvider).stream.position,
);

final durationProvider = StreamProvider<Duration>(
  (ref) => ref.watch(playerProvider).stream.duration,
);

final playlistStreamProvider = StreamProvider<Playlist>(
  (ref) => ref.watch(playerProvider).stream.playlist,
);

final shuffleStateProvider = StreamProvider<bool>(
  (ref) => ref.watch(playerProvider).stream.shuffle,
);

final loopStateProvider = StreamProvider<PlaylistMode>((ref) async* {
  await for (final mode in ref.watch(playerProvider).stream.playlistMode) {
    yield mode;
  }
});

/// The song currently loaded by the engine. Derived from the playlist stream,
/// so it updates automatically when tracks auto-advance.
final currentSongProvider = Provider<Song?>((ref) {
  final playlist = ref.watch(playlistStreamProvider).value;
  if (playlist == null ||
      playlist.index < 0 ||
      playlist.index >= playlist.medias.length) {
    return null;
  }
  final path = playlist.medias[playlist.index].uri;
  final library = ref.watch(libraryControllerProvider).songs;
  for (final song in library) {
    if (song.path == path) return song;
  }
  // Track is playing but no longer part of the scanned library.
  return Song(
    path: path,
    title: fallbackTrackName(path),
    artist: 'Unknown Artist',
  );
});



// ---------------------------------------------------------------------------
// Artwork (lazy, LRU-cached in memory only)
// ---------------------------------------------------------------------------

final artworkProvider = FutureProvider.family<Uint8List?, String>(
  (ref, path) => ArtworkRepository.load(path),
);

// ---------------------------------------------------------------------------
// Favorites
// ---------------------------------------------------------------------------

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, Set<String>>(
  (ref) {
    return FavoritesNotifier();
  },
);

class FavoritesNotifier extends StateNotifier<Set<String>> {
  static const String _favoritesKey = 'favorite_music';

  FavoritesNotifier() : super(<String>{}) {
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final favorites = prefs.getStringList(_favoritesKey) ?? [];

    state = favorites.toSet();
  }

  Future<void> toggle(String path) async {
    final next = Set<String>.of(state);

    if (next.contains(path)) {
      next.remove(path);
    } else {
      next.add(path);
    }

    state = next;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(_favoritesKey, next.toList());
  }

  bool isFavorite(String path) {
    return state.contains(path);
  }
}

// ---------------------------------------------------------------------------
// Browsing state (search / filters / sorting)
// ---------------------------------------------------------------------------

final searchQueryProvider = StateProvider<String>((ref) => '');

enum HomeTab { all, favorites, recommended }

final homeTabProvider = StateProvider<HomeTab>((ref) => HomeTab.all);

const String _sortFieldKey = 'sort_field';
const String _sortAscendingKey = 'sort_ascending';

/// Persisted sorting selection so the layout survives app restarts.
final sortProvider = StateNotifierProvider<SortController, SortSpec>(
  (ref) => SortController(),
);

class SortController extends StateNotifier<SortSpec> {
  SortController() : super(const SortSpec(SortField.title)) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fieldIndex = prefs.getInt(_sortFieldKey);
      final ascending = prefs.getBool(_sortAscendingKey) ?? true;
      if (fieldIndex != null &&
          fieldIndex >= 0 &&
          fieldIndex < SortField.values.length) {
        state = SortSpec(SortField.values[fieldIndex], ascending: ascending);
      } else if (!ascending) {
        state = SortSpec(state.field, ascending: false);
      }
    } catch (_) {}
  }

  Future<void> setField(SortField field) async {
    if (field == state.field) {
      await setAscending(!state.ascending);
      return;
    }
    await _apply(SortSpec(field));
  }

  Future<void> setAscending(bool ascending) =>
      _apply(SortSpec(state.field, ascending: ascending));

  Future<void> toggleDirection() => setAscending(!state.ascending);

  Future<void> _apply(SortSpec spec) async {
    state = spec;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_sortFieldKey, spec.field.index);
      await prefs.setBool(_sortAscendingKey, spec.ascending);
    } catch (_) {}
  }
}

/// Songs matching search/filters, sorted by the active [SortSpec].
final homeVisibleSongsProvider = Provider<List<Song>>((ref) {
  final songs = ref.watch(libraryControllerProvider).songs;
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final tab = ref.watch(homeTabProvider);
  final favorites = ref.watch(favoritesProvider);
  final sort = ref.watch(sortProvider);

  final source = switch (tab) {
    HomeTab.all => songs,
    HomeTab.favorites => [
        for (final song in songs)
          if (favorites.contains(song.path)) song,
      ],
    HomeTab.recommended => ref.watch(recommendedSongsProvider),
  };

  final filtered = [
    for (final song in source)
      if (query.isEmpty ||
          song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query) ||
          (song.album?.toLowerCase().contains(query) ?? false))
        song,
  ];

  if (filtered.length > 1 && tab != HomeTab.recommended) {
    filtered.sort(sort.compare);
  }
  return filtered;
});


/// Songs marked as favorite, in library order.
final favoriteSongsProvider = Provider<List<Song>>((ref) {
  final songs = ref.watch(libraryControllerProvider).songs;
  final favorites = ref.watch(favoritesProvider);
  return [
    for (final song in songs)
      if (favorites.contains(song.path)) song,
  ];
});

/// Songs currently loaded in the playback queue.
final queueSongsProvider = Provider<List<Song>>((ref) {
  final playlist = ref.watch(playlistStreamProvider).value;
  if (playlist == null || playlist.medias.isEmpty) return const <Song>[];
  final songs = ref.watch(libraryControllerProvider).songs;
  final byPath = {for (final song in songs) song.path: song};
  return [
    for (final media in playlist.medias)
      byPath[media.uri] ??
          Song(
            path: media.uri,
            title: fallbackTrackName(media.uri),
            artist: 'Unknown Artist',
          ),
  ];
});

// ---------------------------------------------------------------------------
// Recently played + recommendations
// ---------------------------------------------------------------------------

const String _recentKey = 'recently_played';
const int _recentLimit = 30;

class RecentPlayedController extends StateNotifier<List<String>> {
  RecentPlayedController() : super(const <String>[]) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_recentKey);
      if (saved != null) state = saved;
    } catch (_) {}
  }

  Future<void> record(String path) async {
    if (path.isEmpty) return;
    if (state.isNotEmpty && state.first == path) return;
    final next = [
      path,
      ...state.where((p) => p != path),
    ];
    if (next.length > _recentLimit) next.removeRange(_recentLimit, next.length);
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentKey, next);
    } catch (_) {}
  }

  Future<void> clear() async {
    state = const <String>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentKey);
    } catch (_) {}
  }
}

final recentlyPlayedProvider =
    StateNotifierProvider<RecentPlayedController, List<String>>(
      (ref) => RecentPlayedController(),
    );

/// Keeps listening to playback state; watch this once to start recording.
final recentPlayTrackerProvider = Provider<void>((ref) {
  final notifier = ref.read(recentlyPlayedProvider.notifier);
  ref.listen(currentSongProvider, (_, next) {
    if (next != null && (ref.read(isPlayingProvider).value ?? false)) {
      notifier.record(next.path);
    }
  });
  ref.listen(isPlayingProvider, (_, next) {
    if (next.value ?? false) {
      final song = ref.read(currentSongProvider);
      if (song != null) notifier.record(song.path);
    }
  });
});

Set<String> _titleTokens(String title) {
  final stop = {
    'the', 'and', 'for', 'with', 'remix', 'official', 'audio', 'lyrics',
    'video', 'feat', 'ft', 'www', 'com', 'mp3',
  };
  return {
    for (final part in title.toLowerCase().split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
      if (part.length > 2 && !stop.contains(part)) part,
  };
}

/// Songs similar to what the user listened to recently (same artist, album,
/// or overlapping title words). Falls back to newest songs before any history.
final recommendedSongsProvider = Provider<List<Song>>((ref) {
  final songs = ref.watch(libraryControllerProvider).songs;
  final history = ref.watch(recentlyPlayedProvider);
  if (songs.isEmpty) return const <Song>[];

  final byPath = {for (final song in songs) song.path: song};
  final recentSongs = [
    for (final path in history)
      if (byPath[path] != null) byPath[path]!,
  ];

  if (recentSongs.isEmpty) {
    final sorted = [...songs]
      ..sort(
        (a, b) => (b.dateModified?.millisecondsSinceEpoch ?? 0).compareTo(
          a.dateModified?.millisecondsSinceEpoch ?? 0,
        ),
      );
    return sorted.take(40).toList();
  }

  final recentPaths = history.toSet();
  final recentArtists = {
    for (final s in recentSongs)
      if (s.artist.trim().isNotEmpty &&
          s.artist.trim().toLowerCase() != 'unknown artist')
        s.artist.trim().toLowerCase(),
  };
  final recentAlbums = {
    for (final s in recentSongs)
      if (s.album != null && s.album!.trim().isNotEmpty)
        s.album!.trim().toLowerCase(),
  };
  final recentTokens = {
    for (final s in recentSongs) ..._titleTokens(s.title),
  };

  int score(Song song) {
    var value = 0;
    final artist = song.artist.trim().toLowerCase();
    final album = song.album?.trim().toLowerCase();
    if (artist.isNotEmpty && recentArtists.contains(artist)) value += 4;
    if (album != null && album.isNotEmpty && recentAlbums.contains(album)) {
      value += 3;
    }
    var shared = 0;
    for (final token in _titleTokens(song.title)) {
      if (recentTokens.contains(token)) shared++;
    }
    value += shared.clamp(0, 3);
    return value;
  }

  var pool = [
    for (final song in songs)
      if (!recentPaths.contains(song.path)) song,
  ];
  if (pool.isEmpty) pool = [...songs];

  final scored = [
    for (final song in pool) (song: song, score: score(song)),
  ]..sort((a, b) {
      final diff = b.score.compareTo(a.score);
      if (diff != 0) return diff;
      return a.song.title.toLowerCase().compareTo(b.song.title.toLowerCase());
    });

  final similar = [
    for (final entry in scored)
      if (entry.score > 0) entry.song,
  ];
  if (similar.isNotEmpty) return similar.take(40).toList();
  return scored.take(40).map((e) => e.song).toList();
});

// ---------------------------------------------------------------------------
// User-created playlists
// ---------------------------------------------------------------------------

class UserPlaylist {
  const UserPlaylist({
    required this.id,
    required this.name,
    required this.paths,
  });

  final String id;
  final String name;
  final List<String> paths;

  UserPlaylist copyWith({String? name, List<String>? paths}) {
    return UserPlaylist(
      id: id,
      name: name ?? this.name,
      paths: paths ?? this.paths,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'paths': paths};

  static UserPlaylist? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! String || name is! String) return null;
    final paths = raw['paths'];
    return UserPlaylist(
      id: id,
      name: name,
      paths: paths is List ? paths.whereType<String>().toList() : const [],
    );
  }
}

const String _playlistsKey = 'user_playlists';

class UserPlaylistsController extends StateNotifier<List<UserPlaylist>> {
  UserPlaylistsController() : super(const <UserPlaylist>[]) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playlistsKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      state = decoded
          .map(UserPlaylist.fromJson)
          .whereType<UserPlaylist>()
          .toList();
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _playlistsKey,
        jsonEncode([for (final p in state) p.toJson()]),
      );
    } catch (_) {}
  }

  Future<void> create(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    state = [
      ...state,
      UserPlaylist(id: id, name: trimmed, paths: const []),
    ];
    await _persist();
  }

  Future<void> rename(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    state = [
      for (final p in state)
        if (p.id == id) p.copyWith(name: trimmed) else p,
    ];
    await _persist();
  }

  Future<void> delete(String id) async {
    state = [
      for (final p in state)
        if (p.id != id) p,
    ];
    await _persist();
  }

  Future<void> addSong(String id, String path) async {
    state = [
      for (final p in state)
        if (p.id == id && !p.paths.contains(path))
          p.copyWith(paths: [...p.paths, path])
        else
          p,
    ];
    await _persist();
  }

  Future<void> removeSong(String id, String path) async {
    state = [
      for (final p in state)
        if (p.id == id)
          p.copyWith(paths: p.paths.where((e) => e != path).toList())
        else
          p,
    ];
    await _persist();
  }
}

final userPlaylistsProvider =
    StateNotifierProvider<UserPlaylistsController, List<UserPlaylist>>(
      (ref) => UserPlaylistsController(),
    );

UserPlaylist? _findPlaylist(List<UserPlaylist> list, String id) {
  for (final p in list) {
    if (p.id == id) return p;
  }
  return null;
}

final playlistByIdProvider = Provider.family<UserPlaylist?, String>((
  ref,
  id,
) {
  return _findPlaylist(ref.watch(userPlaylistsProvider), id);
});

final playlistSongsProvider = Provider.family<List<Song>, String>((ref, id) {
  final playlist = ref.watch(playlistByIdProvider(id));
  if (playlist == null) return const <Song>[];
  final songs = ref.watch(libraryControllerProvider).songs;
  final byPath = {for (final song in songs) song.path: song};
  return [
    for (final path in playlist.paths)
      byPath[path] ??
          Song(
            path: path,
            title: fallbackTrackName(path),
            artist: 'Unknown Artist',
          ),
  ];
});

final navbarindexProvider = StateProvider<int>(
  (ref) => 0
);