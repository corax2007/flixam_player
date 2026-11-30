import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_theme.dart';

/// Horizontale Anbieter-Filterleiste direkt unter dem Hero.
class FlixamProviderBar extends StatelessWidget {
  final List<Map<String, dynamic>> providers;
  final int? selectedId;
  final FocusNode navFocusNode;
  final void Function(int? id) onSelected;

  const FlixamProviderBar({
    super.key,
    required this.providers,
    required this.selectedId,
    required this.navFocusNode,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      child: SizedBox(
        height: 56,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: providers.length + 1,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (ctx, i) {
            final id = i == 0 ? null : (providers[i - 1]['id'] as int?);
            final label = i == 0
                ? 'Alle'
                : (providers[i - 1]['name']?.toString() ?? 'Anbieter');
            final active = selectedId == id;
            return _ProviderChip(
              label: label,
              active: active,
              first: i == 0,
              navFocusNode: navFocusNode,
              onTap: () => onSelected(id),
            );
          },
        ),
      ),
    );
  }
}

class _ProviderChip extends StatelessWidget {
  final String label;
  final bool active;
  final bool first;
  final FocusNode navFocusNode;
  final VoidCallback onTap;
  const _ProviderChip({
    required this.label,
    required this.active,
    required this.first,
    required this.navFocusNode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.arrowLeft &&
            first) {
          navFocusNode.requestFocus();
          return KeyEventResult.handled;
        }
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
          return GestureDetector(
            onTap: onTap,
            child: AnimatedScale(
              scale: focused ? 1.04 : 1.0,
              duration: const Duration(milliseconds: 160),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: active
                      ? FlixamTvTheme.lime
                      : FlixamTvTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: focused
                      ? Border.all(color: FlixamTvTheme.lime, width: 2.5)
                      : Border.all(color: Colors.white.withValues(alpha: 0.10)),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active
                        ? FlixamTvTheme.canvas
                        : FlixamTvTheme.textPrimary,
                    fontSize: 12,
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
