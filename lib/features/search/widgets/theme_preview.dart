import 'package:flutter/material.dart';

class ThemePreview extends StatelessWidget {
  const ThemePreview({
    super.key,
    required this.label,
    required this.dark,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool dark;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final screen = dark ? const Color(0xFF0F1310) : const Color(0xFFF7F3EA);
    final frame = dark ? const Color(0xFF242B25) : const Color(0xFFEAE4D8);
    final text = dark ? const Color(0xFFF2F4ED) : const Color(0xFF232B25);
    final muted = dark ? const Color(0xFF8E9A90) : const Color(0xFF9A9A8E);
    final track = dark ? const Color(0xFF343D36) : const Color(0xFFE4DECF);
    final onAccent = accent.computeLuminance() > 0.5
        ? const Color(0xFF10150F)
        : Colors.white;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 118,
            height: 208,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: frame,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: selected ? accent : Theme.of(context).dividerColor,
                width: selected ? 2.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withAlpha(selected ? (dark ? 80 : 55) : 18),
                  blurRadius: selected ? 16 : 8,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                color: screen,
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _bar(12, 3, muted),
                        const Spacer(),
                        Container(
                          width: 28,
                          height: 8,
                          decoration: BoxDecoration(
                            color: text,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const Spacer(),
                        _bar(12, 3, muted),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withAlpha(dark ? 90 : 60),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.music_note_rounded,
                        color: onAccent,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _bar(56, 5, text.withAlpha(200)),
                    const SizedBox(height: 4),
                    _bar(34, 4, muted),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 56,
                              child: Container(color: accent),
                            ),
                            Expanded(
                              flex: 44,
                              child: Container(color: track),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.skip_previous_rounded,
                          size: 15,
                          color: muted,
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            size: 16,
                            color: onAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(Icons.skip_next_rounded, size: 15, color: muted),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      width: 34,
                      height: 3,
                      decoration: BoxDecoration(
                        color: muted.withAlpha(120),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? accent
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(double width, double height, Color color) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
  }
}
