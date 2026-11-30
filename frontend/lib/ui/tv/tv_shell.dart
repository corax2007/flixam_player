import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_nav_rail.dart';
import 'tv_status_bar.dart';
import 'tv_theme.dart';

/// Leanback-Hülle für alle Fire-TV-Seiten außer der Startseite.
/// Der Inhalt bleibt der bestehende Seiteninhalt; hier wird nur die
/// Joyn-Navigation und die Statusleiste darübergelegt.
class FlixamTvShell extends StatefulWidget {
  final String title;
  final String activeView;
  final Widget child;
  final bool vpnActive;
  final String? traktStatus;
  final void Function(String view) onNavigate;
  final VoidCallback onSettings;
  final void Function(String query) onSearch;

  const FlixamTvShell({
    super.key,
    required this.title,
    required this.activeView,
    required this.child,
    required this.vpnActive,
    required this.traktStatus,
    required this.onNavigate,
    required this.onSettings,
    required this.onSearch,
  });

  @override
  State<FlixamTvShell> createState() => _FlixamTvShellState();
}

class _FlixamTvShellState extends State<FlixamTvShell> {
  final FocusNode _navFocus = FocusNode();
  final FocusNode _contentFocus = FocusNode();
  bool _navExpanded = false;

  @override
  void dispose() {
    _navFocus.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_navExpanded || _navFocus.hasFocus) {
      _navFocus.unfocus();
      _contentFocus.requestFocus();
      setState(() => _navExpanded = false);
      return;
    }
    widget.onNavigate('home');
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: FlixamTvTheme.theme(),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _handleBack,
          const SingleActivator(LogicalKeyboardKey.goBack): _handleBack,
        },
        child: Focus(
          focusNode: _contentFocus,
          child: Scaffold(
            backgroundColor: FlixamTvTheme.canvas,
            body: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    padding:
                        EdgeInsets.only(left: _navExpanded ? 220 : 72),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: FlixamTvTheme.textPrimary,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(child: widget.child),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: FlixamTvNavRail(
                    focusNode: _navFocus,
                    activeView: widget.activeView,
                    onExpandedChanged: (v) =>
                        setState(() => _navExpanded = v),
                    onNavigate: widget.onNavigate,
                    onSettings: widget.onSettings,
                    onSearch: widget.onSearch,
                  ),
                ),
                Positioned(
                  top: 24,
                  right: 36,
                  child: IgnorePointer(
                    child: FlixamStatusPillBar(
                      vpnActive: widget.vpnActive,
                      traktStatus: widget.traktStatus,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
