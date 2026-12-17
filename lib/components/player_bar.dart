import 'dart:math' as math;

import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/features/library/viewmodel/lib_providers.dart';
import 'package:nexar_app/services/models.dart';
import 'package:nexar_app/services/utils.dart';
import 'package:solar_icons/solar_icons.dart';

import '../screens/now_playing_sheet.dart';
import '../services/audio_service.dart';
import '../services/providers.dart';
import 'song_tile.dart';

/// Transport controls shared by the mini bar, side panel and full player.
class TransportControls extends ConsumerWidget {
  const TransportControls({
    super.key,
    this.size = 24,
    this.playSize = 56,
    this.showExtras = true,
    required this.song,
  });

  final double size;
  final double playSize;

  /// Whether shuffle/repeat buttons are included.
  final bool showExtras;
  final Song song;


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coverColor = ref.watch(coverColorProvider).value;
    final design = ref.watch(activeDesignProvider);
    final audio = ref.read(audioServiceProvider);
    final isPlaying = ref.watch(isPlayingProvider).value ?? false;
    final loopMode =
        ref.watch(loopStateProvider).value ?? PlaylistMode.none;


    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        
        if (showExtras)
          _ToggleIcon(
            active: ref.watch(shuffleStateProvider).value ?? false,
            onToggle: () {
              final enabled =
                  !(ref.read(shuffleStateProvider).value ?? false);
              audio.setShuffle(enabled);
            },
            icon: SolarIconsOutline.shuffle,
            size: size,
            activeTooltip: 'Shuffle on',
            inactiveTooltip: 'Shuffle off',
          ),
        IconButton(
          tooltip: 'Previous',
          onPressed: audio.previous,
          icon: Icon(SolarIconsBold.skipPrevious, size: size),
          color: design.textPrimary,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color:  design.accent.withAlpha(150),
            borderRadius: BorderRadius.circular(playSize),
            child: InkWell(
              borderRadius: BorderRadius.circular(playSize),
              onTap: audio.togglePlayPause,
              child: SizedBox(
                width: playSize,
                height: playSize,
                child: Icon(
                  isPlaying
                      ? SolarIconsBold.pause
                      : SolarIconsBold.play,
                  color:  design.textPrimary,
                  size: playSize * 0.5,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next',
          onPressed: audio.next,
          icon: Icon(SolarIconsBold.skipNext, size: size),
          color: design.textPrimary,
        ),

        if (showExtras)
          _ToggleIcon(
            active: loopMode != PlaylistMode.none,
            onToggle: () {
              // Cycle: off -> repeat all -> repeat one -> off.
              final next = switch (loopMode) {
                PlaylistMode.none => PlaylistMode.loop,
                PlaylistMode.loop => PlaylistMode.single,
                PlaylistMode.single => PlaylistMode.none,
              };
              audio.setLoop(next);
            },
            icon: loopMode == PlaylistMode.single
                ? SolarIconsBold.repeatOne
                : SolarIconsBold.repeat,
            size: size,
            activeTooltip:
                loopMode == PlaylistMode.single ? 'Repeat one' : 'Repeat all',
            inactiveTooltip: 'Repeat off',
          ),

      
      ],
    );
  }
}

class _ToggleIcon extends ConsumerWidget {
  const _ToggleIcon({
    required this.active,
    required this.onToggle,
    required this.icon,
    required this.size,
    required this.activeTooltip,
    required this.inactiveTooltip,
  });

  final bool active;
  final VoidCallback onToggle;
  final IconData icon;
  final double size;
  final String activeTooltip;
  final String inactiveTooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    final coverColor = ref.watch(coverColorProvider).value;
    return IconButton(
      tooltip: active ? activeTooltip : inactiveTooltip,
      onPressed: onToggle,
      icon: Icon(icon, size: size),
      color: active ?  design.accent : design.textSecondary,
    );
  }
}

/// Seekable progress bar with optional time labels.
class SeekBar extends ConsumerWidget {
  const SeekBar({super.key, this.withLabels = false});

  final bool withLabels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final design = ref.watch(activeDesignProvider);
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final duration = ref.watch(durationProvider).value ?? Duration.zero;
    final audio = ref.read(audioServiceProvider);
    final thickness = ref.watch(seekBarThicknessProvider);
    final showThumb = ref.watch(seekBarThumbProvider);
    final showLabels = withLabels && ref.watch(seekBarLabelsProvider);
    final style = withLabels
        ? ref.watch(seekBarStyleProvider)
        : SeekBarStyle.line;
    final trackColor =
        design.hasBackdropImage ? Colors.white24 : design.dividerColor;

    if (style != SeekBarStyle.line) {
      return switch (style) {
        SeekBarStyle.curved => _CurvedSeekBar(
            position: position,
            duration: duration,
            onSeek: audio.seek,
            design: design,
            showThumb: showThumb,
            showLabels: showLabels,
            thickness: thickness,
          ),
        SeekBarStyle.wave => _WaveSeekBar(
            position: position,
            duration: duration,
            onSeek: audio.seek,
            design: design,
            showThumb: showThumb,
            showLabels: showLabels,
            thickness: thickness,
          ),
        SeekBarStyle.blocks => _BlocksSeekBar(
            position: position,
            duration: duration,
            onSeek: audio.seek,
            design: design,
            showLabels: showLabels,
            thickness: thickness,
          ),
        SeekBarStyle.line => const SizedBox.shrink(),
      };
    }

    return ProgressBar(
      progress: position,
      total: duration,
      onSeek: audio.seek,
      barHeight: thickness.height,
      baseBarColor: trackColor,
      progressBarColor: design.accent,
      bufferedBarColor:
          design.hasBackdropImage ? Colors.white38 : design.dividerColor,
      thumbColor: design.accent,
      thumbRadius: showThumb ? (showLabels ? 5 : 3) : 0,
      barCapShape: BarCapShape.round,
      timeLabelLocation: showLabels
          ? TimeLabelLocation.below
          : TimeLabelLocation.none,
      timeLabelTextStyle: design.subtitleStyle.copyWith(fontSize: 11),
    );
  }
}

/// Spinning circular album artwork surrounded by a circular seek ring.
/// Used by the full player when the "Circle" progress-bar style is active.
class CircularPlayerArt extends ConsumerStatefulWidget {
  const CircularPlayerArt({
    super.key,
    required this.song,
    required this.diameter,
  });

  final Song song;
  final double diameter;

  @override
  ConsumerState<CircularPlayerArt> createState() => _CircularPlayerArtState();
}

class _CircularPlayerArtState extends ConsumerState<CircularPlayerArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;
  double? _dragFraction;
  double? _lastAngle;
  double? _dragStartFraction;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(isPlayingProvider).value ?? false) _spin.repeat();
    });
  }

  @override
  void didUpdateWidget(covariant CircularPlayerArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.path != widget.song.path) {
      _spin.value = 0;
      if (ref.read(isPlayingProvider).value ?? false) _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  double _angleAt(Offset local, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = local.dx - center.dx;
    final dy = local.dy - center.dy;
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    return angle;
  }

  double _angleDelta(double from, double to) {
    var diff = to - from;
    while (diff > math.pi) {
      diff -= 2 * math.pi;
    }
    while (diff < -math.pi) {
      diff += 2 * math.pi;
    }
    return diff;
  }

  bool _isRingPoint(Offset local, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final distance = (local - center).distance;
    return distance >= widget.diameter / 2 - 6;
  }

  void _finishScrub(Duration duration, AudioService audio) {
    final fraction = _dragFraction;
    if (fraction != null && duration.inMilliseconds > 0) {
      audio.seek(
        Duration(milliseconds: (duration.inMilliseconds * fraction).round()),
      );
    }
    _dragStartFraction = null;
    _lastAngle = null;
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() => _dragFraction = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final design = ref.watch(activeDesignProvider);
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final duration = ref.watch(durationProvider).value ?? Duration.zero;
    final audio = ref.read(audioServiceProvider);
    final showLabels = ref.watch(seekBarLabelsProvider);
    final showThumb = ref.watch(seekBarThumbProvider);
    final thickness = ref.watch(seekBarThicknessProvider);
    final total = duration.inMilliseconds;
    final realFraction = _fractionOf(position, duration);
    final fraction = _dragFraction ?? realFraction;
    final trackColor =
        design.hasBackdropImage ? Colors.white24 : design.dividerColor;
    final side = widget.diameter + 34;

    ref.listen(isPlayingProvider, (_, next) {
      final playing = next.value ?? false;
      if (playing && !_spin.isAnimating) {
        _spin.repeat();
      } else if (!playing && _spin.isAnimating) {
        _spin.stop();
      }
    });

    ref.listen(positionProvider, (_, next) {
      if (_dragFraction != null && _lastAngle == null && next.value != null) {
        setState(() => _dragFraction = null);
      }
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: side,
          height: side,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: widget.diameter,
                    height: widget.diameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(70),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: RotationTransition(
                        turns: _spin,
                        child: AlbumArt(
                          song: widget.song,
                          size: widget.diameter,
                          radius: widget.diameter / 2,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        if (total <= 0 ||
                            !_isRingPoint(details.localPosition, size)) {
                          return;
                        }
                        final value =
                            (_angleAt(details.localPosition, size) /
                                    (2 * math.pi))
                                .clamp(0.0, 1.0);
                        setState(() => _dragFraction = value);
                        audio.seek(
                          Duration(
                            milliseconds: (total * value).round(),
                          ),
                        );
                        Future<void>.delayed(
                          const Duration(milliseconds: 450),
                          () {
                            if (!mounted) return;
                            setState(() => _dragFraction = null);
                          },
                        );
                      },
                      onPanStart: (details) {
                        if (total <= 0 ||
                            !_isRingPoint(details.localPosition, size)) {
                          return;
                        }
                        _lastAngle = _angleAt(details.localPosition, size);
                        _dragStartFraction = fraction;
                        setState(() => _dragFraction = fraction);
                      },
                      onPanUpdate: (details) {
                        if (_lastAngle == null || _dragStartFraction == null) {
                          return;
                        }
                        final angle = _angleAt(details.localPosition, size);
                        final delta = _angleDelta(_lastAngle!, angle);
                        _lastAngle = angle;
                        final next = ((_dragFraction ?? _dragStartFraction ?? fraction) +
                                delta / (2 * math.pi))
                            .clamp(0.0, 1.0);
                        setState(() => _dragFraction = next);
                      },
                      onPanEnd: (_) => _finishScrub(duration, audio),
                      onPanCancel: () {
                        _lastAngle = null;
                        _dragStartFraction = null;
                      },
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: fraction),
                        duration: _lastAngle != null
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedFraction, _) => CustomPaint(
                          painter: _RingSeekPainter(
                            fraction: animatedFraction,
                            accent: design.accent,
                            track: trackColor,
                            thickness: thickness.height + 2,
                            showThumb: showThumb,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (showLabels) ...[
          const SizedBox(height: 6),
          SizedBox(
            width: widget.diameter + 6,
            child: _SeekLabels(
              position: _dragFraction != null
                  ? Duration(
                      milliseconds: (total * _dragFraction!).round(),
                    )
                  : position,
              duration: duration,
              design: design,
            ),
          ),
        ],
      ],
    );
  }
}

class _RingSeekPainter extends CustomPainter {
  const _RingSeekPainter({
    required this.fraction,
    required this.accent,
    required this.track,
    required this.thickness,
    required this.showThumb,
  });

  final double fraction;
  final Color accent;
  final Color track;
  final double thickness;
  final bool showThumb;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - thickness - 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -math.pi / 2;

    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );

    if (fraction > 0.001) {
      final sweep = 2 * math.pi * fraction;
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = accent.withAlpha(70)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 7
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round,
      );
    }

    if (showThumb) {
      final angle = startAngle + 2 * math.pi * fraction;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawCircle(point, 8, Paint()..color = Colors.white);
      canvas.drawCircle(point, 5.5, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(covariant _RingSeekPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.accent != accent ||
        oldDelegate.track != track ||
        oldDelegate.thickness != thickness ||
        oldDelegate.showThumb != showThumb;
  }
}

double _fractionOf(Duration position, Duration duration) {
  final total = duration.inMilliseconds;
  if (total <= 0) return 0;
  return (position.inMilliseconds / total).clamp(0.0, 1.0);
}

class _SeekLabels extends StatelessWidget {
  const _SeekLabels({
    required this.position,
    required this.duration,
    required this.design,
  });

  final Duration position;
  final Duration duration;
  final DesignSystem design;

  @override
  Widget build(BuildContext context) {
    final style = design.subtitleStyle.copyWith(fontSize: 11);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(formatDuration(position), style: style),
          Text(formatDuration(duration), style: style),
        ],
      ),
    );
  }
}

class _CurvedSeekBar extends StatelessWidget {
  const _CurvedSeekBar({
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.design,
    required this.showThumb,
    required this.showLabels,
    required this.thickness,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final DesignSystem design;
  final bool showThumb;
  final bool showLabels;
  final SeekBarThickness thickness;

  @override
  Widget build(BuildContext context) {
    final fraction = _fractionOf(position, duration);
    final total = duration.inMilliseconds;
    final trackColor =
        design.hasBackdropImage ? Colors.white24 : design.dividerColor;
    const height = 104.0;

    void seekAt(Offset local, Size size) {
      if (total <= 0) return;
      final cx = size.width / 2;
      final cy = size.height - 4;
      final dy = (cy - local.dy).clamp(0.0, double.infinity);
      final dx = local.dx - cx;
      final angle = math.atan2(dy, dx);
      final value = (1 - angle / math.pi).clamp(0.0, 1.0);
      onSeek(Duration(milliseconds: (total * value).round()));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, height);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => seekAt(details.localPosition, size),
                onPanUpdate: (details) => seekAt(details.localPosition, size),
                child: CustomPaint(
                  painter: _ArcSeekPainter(
                    fraction: fraction,
                    accent: design.accent,
                    track: trackColor,
                    thickness: thickness.height + 2,
                    showThumb: showThumb,
                  ),
                ),
              );
            },
          ),
        ),
        if (showLabels)
          _SeekLabels(position: position, duration: duration, design: design),
      ],
    );
  }
}

class _ArcSeekPainter extends CustomPainter {
  const _ArcSeekPainter({
    required this.fraction,
    required this.accent,
    required this.track,
    required this.thickness,
    required this.showThumb,
  });

  final double fraction;
  final Color accent;
  final Color track;
  final double thickness;
  final bool showThumb;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height - 4;
    final radius = math.min(size.width / 2 - 16, size.height - 16.0);
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    if (fraction > 0.001) {
      final accentPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, math.pi, math.pi * fraction, false, accentPaint);
    }

    if (showThumb) {
      final angle = math.pi + math.pi * fraction;
      final center = Offset(
        cx + radius * math.cos(angle),
        cy + radius * math.sin(angle),
      );
      canvas.drawCircle(center, 8, Paint()..color = Colors.white);
      canvas.drawCircle(center, 5.5, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcSeekPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.accent != accent ||
        oldDelegate.track != track ||
        oldDelegate.thickness != thickness ||
        oldDelegate.showThumb != showThumb;
  }
}

class _WaveSeekBar extends ConsumerStatefulWidget {
  const _WaveSeekBar({
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.design,
    required this.showThumb,
    required this.showLabels,
    required this.thickness,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final DesignSystem design;
  final bool showThumb;
  final bool showLabels;
  final SeekBarThickness thickness;

  @override
  ConsumerState<_WaveSeekBar> createState() => _WaveSeekBarState();
}

class _WaveSeekBarState extends ConsumerState<_WaveSeekBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flow;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(isPlayingProvider).value ?? false) _flow.repeat();
    });
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = widget.design;
    final fraction = _fractionOf(widget.position, widget.duration);
    final total = widget.duration.inMilliseconds;
    final trackColor =
        design.hasBackdropImage ? Colors.white24 : design.dividerColor;
    const height = 30.0;

    ref.listen(isPlayingProvider, (_, next) {
      final playing = next.value ?? false;
      if (playing && !_flow.isAnimating) {
        _flow.repeat();
      } else if (!playing && _flow.isAnimating) {
        _flow.stop();
      }
    });

    void seekAt(Offset local, Size size) {
      if (total <= 0) return;
      final value = (local.dx / size.width).clamp(0.0, 1.0);
      widget.onSeek(Duration(milliseconds: (total * value).round()));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, height);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => seekAt(details.localPosition, size),
                onPanUpdate: (details) => seekAt(details.localPosition, size),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: fraction),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedFraction, _) => AnimatedBuilder(
                    animation: _flow,
                    builder: (context, _) => CustomPaint(
                      painter: _WaveSeekPainter(
                        fraction: animatedFraction,
                        phase: _flow.value * 2 * math.pi,
                        accent: design.accent,
                        track: trackColor,
                        thickness: widget.thickness.height,
                        showThumb: widget.showThumb,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (widget.showLabels)
          _SeekLabels(
            position: widget.position,
            duration: widget.duration,
            design: design,
          ),
      ],
    );
  }
}

class _WaveSeekPainter extends CustomPainter {
  const _WaveSeekPainter({
    required this.fraction,
    required this.phase,
    required this.accent,
    required this.track,
    required this.thickness,
    required this.showThumb,
  });

  final double fraction;
  final double phase;
  final Color accent;
  final Color track;
  final double thickness;
  final bool showThumb;

  double _waveY(double x, double amplitude, double centerY) {
    return centerY + amplitude * math.sin((x / 110.0) * 2 * math.pi + phase);
  }

  Path _wavePath(Size size, double amplitude, double centerY) {
    final path = Path();
    for (var x = 0.0; x <= size.width; x += 2) {
      final y = _waveY(x, amplitude, centerY);
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final amplitude = math.max(2.0, (size.height / 2 - thickness / 2 - 1) * 0.8);
    final path = _wavePath(size, amplitude, centerY);

    canvas.drawPath(
      path,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );

    final accentPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;

    final progressWidth = size.width * fraction;
    if (progressWidth > 0.5) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, progressWidth, size.height));
      canvas.drawPath(path, accentPaint);
      canvas.restore();
    }

    if (showThumb) {
      final x = progressWidth.clamp(0.0, size.width);
      final y = _waveY(x, amplitude, centerY);
      canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveSeekPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.phase != phase ||
        oldDelegate.accent != accent ||
        oldDelegate.track != track ||
        oldDelegate.thickness != thickness ||
        oldDelegate.showThumb != showThumb;
  }
}

class _BlocksSeekBar extends StatelessWidget {
  const _BlocksSeekBar({
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.design,
    required this.showLabels,
    required this.thickness,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final DesignSystem design;
  final bool showLabels;
  final SeekBarThickness thickness;

  @override
  Widget build(BuildContext context) {
    const segments = 28;
    final fraction = _fractionOf(position, duration);
    final active = (fraction * segments).round();
    final total = duration.inMilliseconds;
    final trackColor =
        design.hasBackdropImage ? Colors.white24 : design.dividerColor;
    final height = math.max(8.0, thickness.height * 2);

    void seekAt(Offset local, Size size) {
      if (total <= 0) return;
      final value = (local.dx / size.width).clamp(0.0, 1.0);
      onSeek(Duration(milliseconds: (total * value).round()));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height + 8,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, height + 8);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => seekAt(details.localPosition, size),
                onPanUpdate: (details) => seekAt(details.localPosition, size),
                child: Center(
                  child: SizedBox(
                    height: height,
                    child: Row(
                      children: [
                        for (var i = 0; i < segments; i++) ...[
                          if (i > 0) const SizedBox(width: 3),
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              decoration: BoxDecoration(
                                color: i < active ? design.accent : trackColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (showLabels)
          _SeekLabels(position: position, duration: duration, design: design),
      ],
    );
  }
}

/// Compact persistent player shown at the bottom of the window.
/// Its width is fully constrained by its parent (fixes the old overflow).
class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({super.key});

  void _openFullPlayer(BuildContext context,WidgetRef ref) {
    final coverColor = ref.watch(coverColorProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: coverColor.value,
      builder: (_) => const NowPlayingSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
  final design = ref.watch(activeDesignProvider);
  final song = ref.watch(currentSongProvider);

  if (song == null) {
    return const SizedBox.shrink();
  }

  final colorAsync = ref.watch(coverColorProvider);
  final showExtra = ref.watch(showExtraProvider);
  final coverColor = colorAsync.value;

  final isFavorite = ref.watch(
    favoritesProvider.select(
      (favorites) => favorites.contains(song.path),
    ),
  );
  final barTint = Color.alphaBlend(
    (coverColor ?? design.accent).withAlpha(28),
    design.surfaceColor,
  );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [barTint, design.surfaceColor],
          ),
        ),
        
        child: ClipRRect(
          borderRadius: BorderRadiusGeometry.circular(100),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SeekBar(),
              SizedBox(height: 6,),
              InkWell(
                borderRadius: BorderRadius.circular(100),
                onTap: () => _openFullPlayer(context,ref),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 10, 12),
                  child: Row(
                    children: [
                      AlbumArt(song: song, size: 44, radius: 10),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              
                              style: design.titleStyle,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: design.subtitleStyle,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (showExtra)
                      TransportControls(
                        size: 20,
                        playSize: 42,
                        showExtras: false,
                        song: song,
                      )
                    else
                      IconButton(
                        tooltip: 'Favorite',
                        onPressed: () {
                          ref.read(favoritesProvider.notifier).toggle(song.path);
                        },
                        icon: Icon(
                          isFavorite
                              ? SolarIconsBold.heartAngle
                              : SolarIconsOutline.heartAngle,
                          color: isFavorite
                              ? design.accent
                              : design.textSecondary,
                          size: 25,
                        ),
                      ),
                      // IconButton(
                      //   tooltip: 'Open player',
                      //   onPressed: () => _openFullPlayer(context,design),
                      //   icon: Icon(
                      //     Icons.keyboard_arrow_up_rounded,
                      //     color: design.textSecondary,
                      //   ),
                      // ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
