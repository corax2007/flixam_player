import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_theme.dart';

/// Expandable linke Navigation fuer den Leanback-Modus.
/// 72 dp eingeklappt, 220 dp bei Fokus. Nur UI - Navigation ueber Callbacks.
class FlixamTvNavRail extends StatefulWidget {
  final FocusNode focusNode;
  final String activeView;
  final void Function(bool expanded) onExpandedChanged;
  final void Function(String view) onNavigate;
  final VoidCallback onSettings;
  final void Function(String query) onSearch;

  const FlixamTvNavRail({
    super.key,
    required this.focusNode,
    required this.activeView,
    required this.onExpandedChanged,
    required this.onNavigate,
    required this.onSettings,
    required this.onSearch,
  });

  @override
  State<FlixamTvNavRail> createState() => _FlixamTvNavRailState();
}

class _FlixamTvNavRailState extends State<FlixamTvNavRail> {
  bool _expanded = false;

  static const _items = <Map<String, dynamic>>[
    {'view': 'search', 'label': 'Suche', 'icon': Icons.search},
    {'view': 'home', 'label': 'Startseite', 'icon': Icons.home_rounded},
    {'view': 'movies', 'label': 'Filme', 'icon': Icons.movie_outlined},
    {'view': 'series', 'label': 'Serien', 'icon': Icons.tv_rounded},
    {'view': 'watchlist', 'label': 'Watchlist', 'icon': Icons.bookmark_border},
    {'view': 'netzwerk', 'label': 'VPN & Netzwerk', 'icon': Icons.vpn_lock_outlined},
    {'view': 'einstellungen', 'label': 'Einstellungen', 'icon': Icons.settings_outlined},
  ];

  void _setExpanded(bool value) {
    if (_expanded == value) return;
    setState(() => _expanded = value);
    widget.onExpandedChanged(value);
  }

  void _activate(String view) {
    switch (view) {
      case 'search':
        widget.onSearch('');
        break;
      case 'einstellungen':
        widget.onSettings();
        break;
      default:
        widget.onNavigate(view);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (focused) => _setExpanded(focused),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: _expanded ? 220 : 72,
        decoration: BoxDecoration(
          color: FlixamTvTheme.rail,
          border: Border(
            right: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
        ),
        child: ClipRect(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(_expanded ? 20 : 17, 18, 8, 18),
                child: Text(
                  _expanded ? 'flixam' : 'fl',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(
                    color: FlixamTvTheme.lime,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (ctx, i) {
                    final item = _items[i];
                    final view = item['view'] as String;
                    final active = widget.activeView == view;
                    return _NavTile(
                      icon: item['icon'] as IconData,
                      label: item['label'] as String,
                      active: active,
                      expanded: _expanded,
                      onTap: () => _activate(view),
                      onFocus: () => _setExpanded(true),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onFocus;

  const _NavTile({
    required this.icon,
    required this.label,
    required this.active,
    required this.expanded,
    required this.onTap,
    required this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        if (focused) onFocus();
      },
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
          duration: const Duration(milliseconds: 180),
          height: 48,
          decoration: BoxDecoration(
            color: active
                ? FlixamTvTheme.lime.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: active ? 28 : 0,
                color: FlixamTvTheme.lime,
              ),
              SizedBox(width: expanded ? 16 : 18),
              Icon(
                icon,
                size: 22,
                color: active ? FlixamTvTheme.lime : FlixamTvTheme.textSecondary,
              ),
              if (expanded) ...[
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active
                          ? FlixamTvTheme.textPrimary
                          : FlixamTvTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
