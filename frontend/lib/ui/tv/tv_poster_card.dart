import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_models.dart';
import 'tv_theme.dart';

/// Fokussierbare Kachel einer Swimlane (16:9 oder 2:3).
class FlixamPosterCard extends StatelessWidget {
  final TvItem item;
  final bool wide;
  final bool first;
  final FocusNode navFocusNode;
  final VoidCallback onFocused;
  final VoidCallback onOpen;
  const FlixamPosterCard({
    super.key,
    required this.item,
    required this.wide,
    required this.first,
    required this.navFocusNode,
    required this.onFocused,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final w = wide ? 260.0 : 165.0;
    final h = wide ? 146.0 : 248.0;
    return Focus(
      onFocusChange: (focused) {
        if (!focused) return;
        onFocused();
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: 0.5,
        );
      },
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft && first) {
          navFocusNode.requestFocus();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.select ||
            event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.space) {
          onOpen();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return GestureDetector(
            onTap: onOpen,
            child: AnimatedScale(
              scale: focused ? 1.07 : 1.0,
              duration: const Duration(milliseconds: 160),
              child: Container(
                width: w,
                height: h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: focused
                        ? FlixamTvTheme.lime
                        : Colors.white.withValues(alpha: 0.12),
                    width: focused ? 3 : 1,
                  ),
                  boxShadow: focused ? [FlixamTvTheme.limeGlow()] : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.backdrop.isNotEmpty && wide)
                      Image.network(item.backdrop,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: FlixamTvTheme.surface))
                    else if (item.poster.isNotEmpty)
                      Image.network(item.poster,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: FlixamTvTheme.surface))
                    else
                      Container(color: FlixamTvTheme.surface),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xD9000000)],
                          stops: [0.45, 1.0],
                        ),
                      ),
                    ),
                    if (item.episodeLabel.isNotEmpty)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: TvBadge(
                          label: item.episodeLabel,
                          color: FlixamTvTheme.cyan,
                          filled: true,
                        ),
                      ),
                    if (!wide && item.rating != null)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: TvBadge(
                          label: '★ ${item.rating}',
                          color: FlixamTvTheme.lime,
                        ),
                      ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 10,
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: FlixamTvTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (wide && item.progress > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: SizedBox(
                          height: 4,
                          child: LinearProgressIndicator(
                            value: item.progress,
                            backgroundColor: Colors.white24,
                            color: FlixamTvTheme.lime,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
