import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_models.dart';
import 'tv_theme.dart';

/// Zentriertes Leanback-Detail-/Aktions-Overlay.
class FlixamActionModal extends StatelessWidget {
  final TvItem item;
  final bool isFavorite;
  final bool isSeen;
  final VoidCallback onPlay;
  final VoidCallback onTrailer;
  final VoidCallback onWatchlist;
  final VoidCallback onSeen;
  final VoidCallback onClose;
  const FlixamActionModal({
    super.key,
    required this.item,
    required this.isFavorite,
    required this.isSeen,
    required this.onPlay,
    required this.onTrailer,
    required this.onWatchlist,
    required this.onSeen,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final actions = <Map<String, dynamic>>[
      {
        'label': '▶ Jetzt ansehen',
        'primary': true,
        'onTap': onPlay,
      },
      {
        'label': 'Trailer abspielen',
        'primary': false,
        'onTap': onTrailer,
      },
      {
        'label': isFavorite
            ? 'Von Watchlist entfernen'
            : 'Zur Watchlist hinzufügen',
        'primary': false,
        'onTap': onWatchlist,
      },
      {
        'label': isSeen ? 'Als ungesehen markieren' : 'Als gesehen markieren',
        'primary': false,
        'onTap': onSeen,
      },
    ];

    return Dialog(
      backgroundColor: FlixamTvTheme.elevated,
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: FocusTraversalGroup(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 560),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 150,
                          height: 225,
                          child: item.poster.isNotEmpty
                              ? Image.network(item.poster,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                      color: FlixamTvTheme.surface))
                              : Container(color: FlixamTvTheme.surface),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: FlixamTvTheme.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (item.year.isNotEmpty)
                                  TvBadge(label: item.year),
                                if (item.rating != null)
                                  TvBadge(
                                    label: '★ ${item.rating}',
                                    color: FlixamTvTheme.lime,
                                  ),
                                if (item.fsk.isNotEmpty)
                                  TvBadge(label: item.fsk),
                                for (final g in item.genres.take(2))
                                  TvBadge(label: g.toUpperCase()),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.overview.isEmpty
                                  ? 'Keine Beschreibung vorhanden.'
                                  : item.overview,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: FlixamTvTheme.textSecondary,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Verfügbare Anbieter',
                    style: TextStyle(
                      color: FlixamTvTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: const [
                      TvBadge(label: 'TMDB', color: FlixamTvTheme.cyan),
                      TvBadge(label: 'STREAMQUELLE'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final a in actions)
                        _ModalAction(
                          label: a['label'] as String,
                          primary: a['primary'] as bool,
                          onTap: a['onTap'] as VoidCallback,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onClose,
                      child: const Text('Schließen (Zurück)'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModalAction extends StatelessWidget {
  final String label;
  final bool primary;
  final VoidCallback onTap;
  const _ModalAction({
    required this.label,
    required this.primary,
    required this.onTap,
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
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: primary
                      ? FlixamTvTheme.lime
                      : (focused
                          ? FlixamTvTheme.lime.withValues(alpha: 0.18)
                          : FlixamTvTheme.surface),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: focused || primary
                        ? FlixamTvTheme.lime
                        : Colors.white.withValues(alpha: 0.10),
                    width: focused ? 2.5 : 1,
                  ),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: primary
                        ? FlixamTvTheme.canvas
                        : FlixamTvTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
