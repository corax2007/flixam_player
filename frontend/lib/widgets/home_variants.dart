import 'dart:ui';
import 'package:flutter/material.dart';
import 'tv_focusable.dart';
import 'kino_home.dart';
import 'netflix_home.dart';
import 'card_mode.dart';

/// Gemeinsame Datenbasis der Home-Designs. Enthält ausschließlich Daten und
/// Callbacks der bestehenden Home-Seite - keine eigene API- oder Prefs-Logik.
class HomeVm {
  final Map<String, dynamic>? data;
  final List<Map<String, dynamic>> resume;
  final List<Map<String, dynamic>> favorites;
  final int downloads;
  final int playlist;
  final bool loading;
  final Map<String, dynamic>? heroItem;
  final List<Map<String, String>>? heroSources;
  final bool heroSourcesLoading;
  final String? trailerKey;
  final String activeView;
  final int Function(String title) positionFor;

  final void Function(Map<String, dynamic> item) onOpenDetail;
  final void Function(String url, String title, {bool resume}) onPlay;
  final void Function(
          Map<String, dynamic> item, String? sourceUrl, String? sourceLabel)
      onHeroPlay;
  final void Function(Map<String, dynamic> item) onHeroChanged;
  final void Function(String key, String title) onTrailer;
  final void Function(String query) onSearch;
  final void Function() onSettings;
  final void Function(String view) onNavigate;
  final void Function(Map<String, dynamic> item) onDownload;

  // Vollständige Filminformationen für das Kino-Detailpanel.
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> item)
      loadDetails;
  final Future<List<Map<String, String>>> Function(String title) loadSources;
  final bool Function(Map<String, dynamic> item) isFavorite;
  final bool Function(Map<String, dynamic> item) isSeen;
  final int Function(String title) ratingFor;
  final String Function(String title) noteFor;
  final void Function(Map<String, dynamic> item) toggleFavorite;
  final void Function(Map<String, dynamic> item) toggleSeen;
  final void Function(String title, int rating) setRating;
  final void Function(String title, String note) setNote;
  final void Function(Map<String, dynamic> person) onCastTap;
  final void Function(
          Map<String, dynamic> episode, List<Map<String, dynamic>> following)
      onPlayEpisode;

  const HomeVm({
    required this.data,
    required this.resume,
    required this.favorites,
    required this.downloads,
    required this.playlist,
    required this.loading,
    required this.heroItem,
    required this.heroSources,
    required this.heroSourcesLoading,
    required this.trailerKey,
    required this.activeView,
    required this.positionFor,
    required this.onOpenDetail,
    required this.onPlay,
    required this.onHeroPlay,
    required this.onHeroChanged,
    required this.onTrailer,
    required this.onSearch,
    required this.onSettings,
    required this.onNavigate,
    required this.onDownload,
    required this.loadDetails,
    required this.loadSources,
    required this.isFavorite,
    required this.isSeen,
    required this.ratingFor,
    required this.noteFor,
    required this.toggleFavorite,
    required this.toggleSeen,
    required this.setRating,
    required this.setNote,
    required this.onCastTap,
    required this.onPlayEpisode,
  });
}

const _gold = Color(0xFFD4AF6E);
const _text = Color(0xFFF3EFEA);
const _muted = Color(0xFF9A9287);
const _panel = Color(0x141B2030);
const _glassPanel = Color(0x99212A3C);
const _glassBorder = Color(0x66D4AF6E);

/// Wählt die Home-Designvariante.
/// 1 = Minimal, 2 = Glass Premium, 3 = Kino, 4 = Netflix, 5 = Card Mode.
Widget buildHomeVariant(HomeVm vm, int variant) {
  if (variant == 1) return MinimalHomeView(vm: vm, glass: false);
  if (variant == 2) return MinimalHomeView(vm: vm, glass: true);
  if (variant == 3) return KinoHomeView(vm: vm);
  if (variant == 4) return NetflixHomeView(vm: vm);
  if (variant == 5) return CardModeView(vm: vm);
  return MinimalHomeView(vm: vm, glass: false);
}

/// Kompaktes „Minimal“-Home-Design: linke Symbolleiste, zentrale Bühne mit
/// Hero und Empfehlungen, rechte Spalte mit Trailern und Fortsetzen-Liste.
class MinimalHomeView extends StatefulWidget {
  final HomeVm vm;
  final bool glass;
  const MinimalHomeView({super.key, required this.vm, this.glass = false});

  @override
  State<MinimalHomeView> createState() => _MinimalHomeViewState();
}

class _MinimalHomeViewState extends State<MinimalHomeView> {
  bool get _g => widget.glass;
  Color get _surface => _g ? _glassPanel : _panel;
  Color get _line => _g ? _glassBorder : _gold.withValues(alpha: 0.22);

  int _tab = 0;
  int _hero = 0;
  bool _showAll = false;
  String _allTitle = '';

  static const _tabLabels = ['Filme', 'Serien', 'Animation', 'Mystery', 'Mehr'];

  List<Map<String, dynamic>> _heroes() {
    final vm = widget.vm;
    final out = <Map<String, dynamic>>[];
    final first = vm.heroItem;
    if (first != null) out.add(first);
    final hero = vm.data?['hero'];
    if (hero is Map) out.add(hero.cast<String, dynamic>());
    for (final section in ((vm.data?['sections'] as List?) ?? [])) {
      if (section is! Map) continue;
      for (final raw in ((section['items'] as List?) ?? []).take(12)) {
        if (raw is! Map) continue;
        final item = raw.cast<String, dynamic>();
        if ((item['backdrop_url']?.toString() ?? '').isEmpty) continue;
        if (out.any((e) => e['title'] == item['title'])) continue;
        out.add(item);
      }
      if (out.length >= 8) break;
    }
    if (out.isEmpty) {
      out.add({
        'title': 'Flixam',
        'overview': 'Startseite wird geladen …',
        'poster_url': '',
        'backdrop_url': '',
      });
    }
    return out;
  }

  List<Map<String, dynamic>> _itemsForTab() {
    final sections = ((widget.vm.data?['sections'] as List?) ?? []);
    final all = <Map<String, dynamic>>[];
    for (final section in sections) {
      if (section is! Map) continue;
      for (final raw in ((section['items'] as List?) ?? [])) {
        if (raw is! Map) continue;
        all.add(raw.cast<String, dynamic>());
      }
    }
    bool match(Map<String, dynamic> it) {
      final type = it['media_type']?.toString() ?? '';
      final genres = (it['genres'] as List?)?.map((g) => g.toString()).toList() ?? [];
      switch (_tab) {
        case 0:
          return type == 'movie';
        case 1:
          return type == 'tv';
        case 2:
          return genres.any((g) =>
              g.toLowerCase().contains('animation') ||
              g.toLowerCase().contains('zeichentrick'));
        case 3:
          return genres.any((g) =>
              g.toLowerCase().contains('mystery') ||
              g.toLowerCase().contains('krimi') ||
              g.toLowerCase().contains('thriller'));
        default:
          return true;
      }
    }

    final filtered = all.where(match).toList();
    final seen = <String>{};
    return filtered.where((it) {
      final t = it['title']?.toString() ?? '';
      if (t.isEmpty || seen.contains(t)) return false;
      seen.add(t);
      return true;
    }).toList();
  }

  void _selectHero(int index) {
    final heroes = _heroes();
    if (heroes.isEmpty) return;
    _hero = index % heroes.length;
    widget.vm.onHeroChanged(heroes[_hero]);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final heroes = _heroes();
    if (_hero >= heroes.length) _hero = 0;
    final hero = heroes[_hero];
    final items = _itemsForTab();
    final wide = MediaQuery.sizeOf(context).width >= 1050;

    return Container(
      decoration: BoxDecoration(
        gradient: _g
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A1030), Color(0xFF0A1020), Color(0xFF160C18)],
              )
            : RadialGradient(
                center: const Alignment(-0.7, -0.7),
                radius: 1.3,
                colors: [
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
                  Theme.of(context).scaffoldBackgroundColor,
                ],
              ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _rail(),
              const SizedBox(width: 10),
              Expanded(
                child: _glass(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _tabs(),
                        const SizedBox(height: 12),
                        _heroCard(hero, wide),
                        const SizedBox(height: 16),
                        _recommendations(items, wide),
                      ],
                    ),
                  ),
                ),
              ),
              if (wide) ...[
                const SizedBox(width: 10),
                SizedBox(width: 270, child: _glass(child: _rightColumn())),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _rail() {
    final vm = widget.vm;
    final nav = <Map<String, dynamic>>[
      {'icon': Icons.apps, 'label': 'Home', 'view': 'home'},
      {'icon': Icons.live_tv, 'label': 'Live TV', 'view': 'live'},
      {'icon': Icons.calendar_month_outlined, 'label': 'Neue Serien', 'view': 'series'},
      {'icon': Icons.favorite_border, 'label': 'Favoriten', 'view': 'favorites'},
      {'icon': Icons.download_outlined, 'label': 'Downloads', 'view': 'downloads'},
      {'icon': Icons.queue_music_outlined, 'label': 'Playlist', 'view': 'playlist'},
      {'icon': Icons.settings_outlined, 'label': 'Einstellungen', 'view': 'settings'},
    ];
    return Container(
      width: 58,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _line),
        boxShadow: _g
            ? const [BoxShadow(color: Color(0x66000000), blurRadius: 24)]
            : null,
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 14),
        itemCount: nav.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (ctx, i) {
          final e = nav[i];
          final view = e['view'] as String;
          final active = view == 'settings'
              ? false
              : vm.activeView == view ||
                  (view == 'home' && vm.activeView.isEmpty);
          return Center(
            child: TvFocusable(
              onTap: () => view == 'settings'
                  ? vm.onSettings()
                  : vm.onNavigate(view),
              builder: (focused) => AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active || focused
                      ? _gold.withValues(alpha: 0.24)
                      : Colors.white.withValues(alpha: 0.05),
                  border: Border.all(
                    color: active || focused ? _gold : Colors.white24,
                  ),
                ),
                child: Icon(
                  e['icon'] as IconData,
                  size: 19,
                  color: active || focused ? _gold : Colors.white70,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _tabLabels.length; i++)
            TvFocusable(
              onTap: () => setState(() {
                _tab = i;
                _showAll = false;
              }),
              builder: (focused) => AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _tab == i || focused
                      ? _gold.withValues(alpha: 0.9)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: _g && (_tab == i || focused)
                      ? const [BoxShadow(color: Color(0x66D4AF6E), blurRadius: 14)]
                      : null,
                ),
                child: Text(
                  _tabLabels[i],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _tab == i || focused ? Colors.black : _muted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _heroCard(Map<String, dynamic> hero, bool wide) {
    final vm = widget.vm;
    final title = hero['title']?.toString() ?? 'Flixam';
    final backdrop = hero['backdrop_url']?.toString() ?? '';
    final overview = hero['overview']?.toString() ?? '';
    final src = (vm.heroSources != null && vm.heroSources!.isNotEmpty)
        ? vm.heroSources!.first
        : null;
    final resumeSecs = vm.positionFor(title);

    return SizedBox(
      width: double.infinity,
      height: wide ? 320 : 250,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (backdrop.isNotEmpty)
              Image.network(
                backdrop,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: _panel),
              )
            else
              Container(color: _panel),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0x99000000), Color(0xFF080A10)],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'NEU & BELIEBT',
                  style: TextStyle(
                      color: _gold, fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 70,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                    ),
                  ),
                  if (wide && overview.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      overview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD8D4CE), fontSize: 12, height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      TvFocusable(
                        onTap: () => vm.onHeroPlay(hero, src?['url'], src?['label']),
                        builder: (focused) => Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                                color: focused ? Colors.white : _gold, width: 2),
                          ),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _gold,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(120, 40),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                            ),
                            onPressed: () =>
                                vm.onHeroPlay(hero, src?['url'], src?['label']),
                            icon: const Icon(Icons.play_arrow, size: 18),
                            label: Text(resumeSecs > 30 ? 'Fortsetzen' : 'Abspielen'),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _text,
                          side: const BorderSide(color: Colors.white38),
                          minimumSize: const Size(110, 40),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: () => vm.onDownload(hero),
                        icon: const Icon(Icons.download_outlined, size: 17),
                        label: const Text('Download'),
                      ),
                      if (vm.trailerKey != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _text,
                            side: const BorderSide(color: Colors.white38),
                            minimumSize: const Size(100, 40),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () =>
                              vm.onTrailer(vm.trailerKey!, title),
                          icon: const Icon(Icons.movie_outlined, size: 17),
                          label: const Text('Trailer'),
                        ),
                      IconButton(
                        tooltip: 'Details',
                        onPressed: () => vm.onOpenDetail(hero),
                        icon: const Icon(Icons.more_horiz, color: _text),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: 12,
              bottom: 18,
              child: Row(
                children: [
                  _arrow(Icons.arrow_back_ios_new,
                      () => _selectHero(_hero - 1)),
                  const SizedBox(width: 6),
                  _arrow(Icons.arrow_forward_ios,
                      () => _selectHero(_hero + 1)),
                ],
              ),
            ),
            if (vm.heroSourcesLoading)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SizedBox(height: 2, child: LinearProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _arrow(IconData icon, VoidCallback onTap) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => CircleAvatar(
        radius: 17,
        backgroundColor: focused ? _gold : Colors.black54,
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon,
              size: 15, color: focused ? Colors.black : Colors.white),
        ),
      ),
    );
  }

  Widget _recommendations(List<Map<String, dynamic>> items, bool wide) {
    if (_showAll) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(_allTitle, true),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in items.take(60)) _posterCard(item, 120, 180),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Das könnte dir gefallen', false),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Keine Titel vorhanden.',
                style: TextStyle(color: _muted, fontSize: 12)),
          )
        else
          SizedBox(
            height: 205,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (ctx, i) => _posterCard(items[i], 128, 190),
            ),
          ),
      ],
    );
  }

  Widget _sectionHeader(String title, bool back) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(width: 3, height: 15, color: _gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    color: _text, fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => setState(() {
              _showAll = !_showAll;
              _allTitle = title;
            }),
            child: Text(_showAll ? 'Zurück' : 'Alle anzeigen',
                style: const TextStyle(color: _gold, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _posterCard(Map<String, dynamic> item, double w, double h) {
    final vm = widget.vm;
    final title = item['title']?.toString() ?? '';
    final poster = item['poster_url']?.toString() ?? '';
    final year = item['year']?.toString() ?? '';
    return TvFocusable(
      onTap: () => vm.onOpenDetail(item),
      builder: (focused) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: focused ? _gold : Colors.white12,
              width: focused ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            poster.isNotEmpty
                ? Image.network(poster,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(color: _panel))
                : Container(
                    color: _panel,
                    alignment: Alignment.center,
                    child: const Icon(Icons.movie_outlined, color: _gold)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                  stops: [0.45, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 7,
              right: 7,
              bottom: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _text, fontSize: 11, fontWeight: FontWeight.w600)),
                  if (year.isNotEmpty)
                    Text(year,
                        style: const TextStyle(color: _muted, fontSize: 9)),
                ],
              ),
            ),
            Positioned(
              right: 5,
              bottom: 4,
              child: CircleAvatar(
                radius: 13,
                backgroundColor: _gold,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.play_arrow,
                      size: 15, color: Colors.black),
                  onPressed: () =>
                      vm.onPlay(item['url']?.toString() ?? '', title),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rightColumn() {
    final vm = widget.vm;
    final trailerItems = _itemsForTab()
        .where((i) => (i['backdrop_url']?.toString() ?? '').isNotEmpty)
        .take(4)
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _roundIcon(Icons.search, _openSearchDialog),
              const SizedBox(width: 6),
              _roundIcon(Icons.notifications_none, () => vm.onNavigate('live')),
              const SizedBox(width: 6),
              _roundIcon(Icons.settings_outlined, vm.onSettings),
              const SizedBox(width: 6),
              CircleAvatar(
                radius: 17,
                backgroundColor: _gold.withValues(alpha: 0.3),
                child: const Text('FL',
                    style: TextStyle(
                        color: _gold, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _sectionHeader('New Trailer', false),
          if (trailerItems.isEmpty)
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text('Keine Trailer vorhanden.',
                  style: TextStyle(color: _muted, fontSize: 11)),
            )
          else
            for (final item in trailerItems) _trailerCard(item),
          const SizedBox(height: 10),
          _sectionHeader('Continue Watching', false),
          if (vm.resume.isEmpty)
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text('Noch keine angefangenen Titel.',
                  style: TextStyle(color: _muted, fontSize: 11)),
            )
          else
            for (final item in vm.resume.take(8)) _resumeRow(item),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _openSearchDialog() async {
    final queryCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Suche'),
        content: TextField(
          controller: queryCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Titel suchen …'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(queryCtrl.text.trim()),
            child: const Text('Suchen'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty && mounted) {
      widget.vm.onSearch(result);
    }
    queryCtrl.dispose();
  }

  Widget _roundIcon(IconData icon, VoidCallback onTap) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => CircleAvatar(
        radius: 17,
        backgroundColor:
            focused ? _gold.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.06),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon, size: 17, color: focused ? _gold : Colors.white70),
        ),
      ),
    );
  }

  Widget _trailerCard(Map<String, dynamic> item) {
    final vm = widget.vm;
    final title = item['title']?.toString() ?? '';
    final backdrop = item['backdrop_url']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TvFocusable(
        onTap: () => vm.onOpenDetail(item),
        builder: (focused) => Container(
          height: 68,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: focused ? _gold : Colors.white12,
                width: focused ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              backdrop.isNotEmpty
                  ? Image.network(backdrop,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: _panel))
                  : Container(color: _panel),
              const DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [Colors.transparent, Color(0xCC000000)])),
              ),
              Positioned(
                left: 8,
                bottom: 7,
                right: 38,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _text,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    const Text('Trailer',
                        style: TextStyle(color: _muted, fontSize: 9)),
                  ],
                ),
              ),
              Positioned(
                right: 6,
                bottom: 8,
                child: CircleAvatar(
                  radius: 13,
                  backgroundColor: _gold,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.play_arrow,
                        size: 15, color: Colors.black),
                    onPressed: () =>
                        vm.onPlay(item['url']?.toString() ?? '', title),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumeRow(Map<String, dynamic> item) {
    final vm = widget.vm;
    final title = item['title']?.toString() ?? '';
    final poster = item['poster_url']?.toString() ?? '';
    final seconds = vm.positionFor(title);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: TvFocusable(
        onTap: () => vm.onOpenDetail(item),
        builder: (focused) => Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: focused ? _gold.withValues(alpha: 0.12) : _panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: focused ? _gold : Colors.white12,
                width: focused ? 2 : 1),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 36,
                  height: 48,
                  child: poster.isNotEmpty
                      ? Image.network(poster,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(color: _panel))
                      : Container(color: _panel),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _text,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    Text(
                      seconds > 30
                        ? '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')} min gespeichert'
                        : item['year']?.toString() ?? '',
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.play_circle_fill,
                    color: _gold, size: 22),
                onPressed: () => vm.onPlay(item['url']?.toString() ?? '', title,
                    resume: seconds > 30),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glass({required Widget child}) {
    final box = Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: _g
            ? const [BoxShadow(color: Color(0x66000000), blurRadius: 26)]
            : null,
      ),
      child: child,
    );
    if (!_g) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: box,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: box,
      ),
    );
  }
}
