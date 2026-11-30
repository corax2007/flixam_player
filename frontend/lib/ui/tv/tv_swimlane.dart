import 'package:flutter/material.dart';
import 'tv_models.dart';
import 'tv_poster_card.dart';
import 'tv_theme.dart';

/// Vertikale Liste mit horizontalen Swimlanes. Die vertikale Scrollung
/// uebernimmt der Content-Scroller des TvHomeScreen.
class FlixamSwimlaneList extends StatelessWidget {
  final List<TvLane> lanes;
  final FocusNode navFocusNode;
  final void Function(TvItem item) onFocused;
  final void Function(TvItem item) onOpen;
  const FlixamSwimlaneList({
    super.key,
    required this.lanes,
    required this.navFocusNode,
    required this.onFocused,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final lane in lanes) _lane(lane),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _lane(TvLane lane) {
    if (lane.items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    lane.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: FlixamTvTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: lane.wide ? 170 : 272,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: lane.items.length,
              itemBuilder: (itemCtx, i) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FlixamPosterCard(
                  item: lane.items[i],
                  wide: lane.wide,
                  first: i == 0,
                  navFocusNode: navFocusNode,
                  onFocused: () => onFocused(lane.items[i]),
                  onOpen: () => onOpen(lane.items[i]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
