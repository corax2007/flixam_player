import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_models.dart';
import 'tv_theme.dart';

/// Dynamisches Hero-Banner des fokussierten Titels (ca. 54 % Viewport).
class FlixamHeroBanner extends StatelessWidget {
  final TvItem? item;
  final bool isFavorite;
  final VoidCallback onPlay;
  final VoidCallback onWatchlist;
  final VoidCallback onDetails;

  const FlixamHeroBanner({
    super.key,
    required this.item,
    required this.isFavorite,
    required this.onPlay,
    required this.onWatchlist,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * 0.54)
        .clamp(300.0, 620.0)
        .toDouble();
    final it = item;
    final title = it?.title ?? 'Flixam';
    final backdrop = it?.backdrop ?? '';

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            layoutBuilder: (currentChild, previousChildren) => Stack(
              fit: StackFit.expand,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
            child: backdrop.isNotEmpty
                ? Image.network(
                    backdrop,
                    key: ValueKey<String>(title),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        Container(color: FlixamTvTheme.surface),
                  )
                : Container(
                    key: const ValueKey<String>('empty'),
                    color: FlixamTvTheme.surface,
                  ),
          ),
          // Links-nach-rechts: Titel always lesbar.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xF20D0F14),
                  Color(0x990D0F14),
                  Color(0x000D0F14),
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),
          // Unten-nach-oben: nahtloser Uebergang in die Swimlanes.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x000D0F14),
                  Color(0x660D0F14),
                  Color(0xFF0D0F14),
                ],
                stops: [0.35, 0.75, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 28,
            right: 28,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (it != null) ...[
                      const TvBadge(label: 'WATCHLIST', color: FlixamTvTheme.cyan),
                      if (it.fsk.isNotEmpty)
                        TvBadge(label: it.fsk, color: FlixamTvTheme.textSecondary),
                      if (it.rating != null)
                        TvBadge(
                          label: '★ ${it.rating}',
                          color: FlixamTvTheme.lime,
                        ),
                      if (it.genres.isNotEmpty)
                        TvBadge(label: it.genres.first.toUpperCase()),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FlixamTvTheme.textPrimary,
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    shadows: [Shadow(blurRadius: 12, color: Colors.black)],
                  ),
                ),
                if (it != null && it.overview.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    it.overview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: FlixamTvTheme.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _ActionButton(
                      label: '▶ Jetzt ansehen',
                      primary: true,
                      onTap: onPlay,
                    ),
                    _ActionButton(
                      label: isFavorite ? '✓ Watchlist' : '+ Watchlist',
                      onTap: onWatchlist,
                    ),
                    _ActionButton(
                      label: 'Details & Trailer',
                      onTap: onDetails,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final bool primary;
  final VoidCallback onTap;
  const _ActionButton({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.select ||
                event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space)) {
          onTap();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: primary
                ? FlixamTvTheme.lime
                : Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(22),
            border: primary
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: primary ? FlixamTvTheme.canvas : FlixamTvTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
