import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tv_action_modal.dart';
import 'tv_hero_banner.dart';
import 'tv_models.dart';
import 'tv_nav_rail.dart';
import 'tv_provider_bar.dart';
import 'tv_status_bar.dart';
import 'tv_swimlane.dart';
import 'tv_theme.dart';

/// Hauptansicht fuer Fire TV / Android TV im Joyn-Stil.
/// Reine Praesentationsschicht: alle Daten und Aktionen kommen ueber
/// [TvHomeData] / [TvCallbacks] aus der bestehenden HomePage.
class TvHomeScreen extends StatefulWidget {
  final TvHomeData data;
  final TvCallbacks callbacks;
  const TvHomeScreen({
    super.key,
    required this.data,
    required this.callbacks,
  });

  @override
  State<TvHomeScreen> createState() => _TvHomeScreenState();
}

class _TvHomeScreenState extends State<TvHomeScreen> {
  final FocusNode _navFocus = FocusNode();
  final FocusNode _contentFocus = FocusNode();
  final ScrollController _scroll = ScrollController();
  Timer? _heroTimer;
  TvItem? _focused;
  TvItem? _modalItem;
  bool _navExpanded = false;

  @override
  void initState() {
    super.initState();
    _focused = widget.data.hero;
  }

  @override
  void didUpdateWidget(covariant TvHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_focused == null && widget.data.hero != null) {
      _focused = widget.data.hero;
    }
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _navFocus.dispose();
    _contentFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _focusItem(TvItem item) {
    _heroTimer?.cancel();
    // Debounce: schnelles Scrollen soll flüssig bleiben.
    _heroTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _focused = item);
    });
  }

  void _openModal(TvItem item) {
    setState(() => _modalItem = item);
  }

  void _handleBack() {
    if (_modalItem != null) {
      setState(() => _modalItem = null);
      _contentFocus.requestFocus();
      return;
    }
    if (_navExpanded || _navFocus.hasFocus) {
      _navFocus.unfocus();
      _contentFocus.requestFocus();
      setState(() => _navExpanded = false);
      return;
    }
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hero = _focused ?? widget.data.hero;
    final callbacks = widget.callbacks;

    return Theme(
      data: FlixamTvTheme.theme(),
      child: DefaultTextStyle(
        style: const TextStyle(
          color: FlixamTvTheme.textPrimary,
          decoration: TextDecoration.none,
        ),
        child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _handleBack,
          const SingleActivator(LogicalKeyboardKey.goBack): _handleBack,
        },
        child: Focus(
          focusNode: _contentFocus,
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedPadding(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(left: _navExpanded ? 220 : 72),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FlixamHeroBanner(
                          item: hero,
                          isFavorite: hero != null && widget.data.isFavorite(hero),
                          onPlay: () {
                            if (hero != null) callbacks.onPlay(hero);
                          },
                          onWatchlist: () {
                            if (hero != null) callbacks.onToggleFavorite(hero);
                          },
                          onDetails: () {
                            if (hero != null) _openModal(hero);
                          },
                        ),
                        const SizedBox(height: 8),
                        FlixamProviderBar(
                          providers: widget.data.providers,
                          selectedId: widget.data.selectedProviderId,
                          navFocusNode: _navFocus,
                          onSelected: callbacks.onProviderSelected,
                        ),
                        const SizedBox(height: 12),
                        FlixamSwimlaneList(
                          lanes: widget.data.lanes,
                          navFocusNode: _navFocus,
                          onFocused: _focusItem,
                          onOpen: _openModal,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: FlixamTvNavRail(
                  focusNode: _navFocus,
                  activeView: 'home',
                  onExpandedChanged: (v) => setState(() => _navExpanded = v),
                  onNavigate: callbacks.onNavigate,
                  onSettings: callbacks.onSettings,
                  onSearch: callbacks.onSearch,
                ),
              ),
              Positioned(
                top: 24,
                right: 36,
                child: IgnorePointer(
                  child: FlixamStatusPillBar(
                    vpnActive: widget.data.vpnActive,
                    traktStatus: widget.data.traktStatus,
                  ),
                ),
              ),
              if (_modalItem != null)
                Positioned.fill(
                  child: Container(
                    color: const Color(0xB3000000),
                    alignment: Alignment.center,
                    child: FocusScope(
                      autofocus: true,
                      child: FlixamActionModal(
                        item: _modalItem!,
                        isFavorite: widget.data.isFavorite(_modalItem!),
                        isSeen: widget.data.isSeen(_modalItem!),
                        onPlay: () {
                          callbacks.onPlay(_modalItem!);
                          _handleBack();
                        },
                        onTrailer: () => callbacks.onTrailer(_modalItem!),
                        onWatchlist: () =>
                            callbacks.onToggleFavorite(_modalItem!),
                        onSeen: () => callbacks.onToggleSeen(_modalItem!),
                        onClose: _handleBack,
                      ),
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
