import 'package:flutter/material.dart';
import 'home_variants.dart';
import 'tv_focusable.dart';

const _kinoGreen = Color(0xFF3BB58E);
const _kinoBg = Color(0xFF0B100E);
const _kinoCard = Color(0xFF121917);
const _kinoText = Color(0xFFF2F5F2);
const _kinoMuted = Color(0xFF8E9A93);

/// Home-Variante „Kino“: linke Navigation, Poster-Karussell und ein
/// ausklappbares Detailpanel. Verwendet ausschließlich Daten und Aktionen
/// der bestehenden Startseite.
class KinoHomeView extends StatefulWidget {
  final HomeVm vm;
  const KinoHomeView({super.key, required this.vm});

  @override
  State<KinoHomeView> createState() => _KinoHomeViewState();
}

class _KinoHomeViewState extends State<KinoHomeView> {
  String _filter = 'Alle';
  bool _asc = false;
  int _selected = 0;
  bool _coverReady = false;
  final TextEditingController _searchCtrl = TextEditingController();

  static const _filters = ['Alle', 'Jetzt im Kino', 'Sci-Fi', 'A–Z'];

  List<Map<String, dynamic>> _items() {
    final all = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final section in ((widget.vm.data?['sections'] as List?) ?? [])) {
      if (section is! Map) continue;
      for (final raw in ((section['items'] as List?) ?? [])) {
        if (raw is! Map) continue;
        final item = raw.cast<String, dynamic>();
        final title = item['title']?.toString() ?? '';
        if (title.isEmpty || seen.contains(title)) continue;
        seen.add(title);
        all.add(item);
      }
    }
    final filtered = all.where((it) {
      final genres = (it['genres'] as List?)
              ?.map((g) => g.toString().toLowerCase()).toList() ??
          [];
      switch (_filter) {
        case 'Jetzt im Kino':
          return it['media_type']?.toString() == 'movie';
        case 'Sci-Fi':
          return genres.any((g) =>
              g.contains('sci-fi') || g.contains('science fiction'));
        case 'A–Z':
          return true;
        default:
          return true;
      }
    }).toList();
    if (_filter == 'A–Z') {
      filtered.sort((a, b) {
        final at = a['title']?.toString() ?? '';
        final bt = b['title']?.toString() ?? '';
        return _asc ? at.compareTo(bt) : bt.compareTo(at);
      });
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    if (!_coverReady && items.isNotEmpty) {
      _coverReady = true;
      _selected = items.length > 4 ? 2 : 0;
    }
    if (_selected >= items.length) _selected = 0;
    final compact = MediaQuery.sizeOf(context).width < 1000;
    final item = items.isEmpty ? null : items[_selected];

    return Scaffold(
      backgroundColor: _kinoBg,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sidebar(compact),
          SizedBox(width: compact ? 10 : 20),
          Expanded(
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _topBar(compact),
                  const SizedBox(height: 18),
                  _carousel(items, compact),
                  const SizedBox(height: 20),
                  Expanded(child: _details(item, compact)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(bool compact) {
    final vm = widget.vm;
    final menu = <Map<String, dynamic>>[
      {'icon': Icons.dashboard_outlined, 'label': 'Dashboard', 'view': 'home'},
      {'icon': Icons.movie_outlined, 'label': 'Filme', 'view': 'home'},
      {'icon': Icons.theaters_outlined, 'label': 'Vorstellungen', 'view': 'series'},
      {'icon': Icons.playlist_play, 'label': 'Playlist', 'view': 'playlist'},
      {'icon': Icons.favorite_border, 'label': 'Favoriten', 'view': 'favorites'},
      {'icon': Icons.play_circle_outline, 'label': 'Fortsetzen', 'view': 'resume'},
      {'icon': Icons.file_download_outlined, 'label': 'Downloads', 'view': 'downloads'},
      {'icon': Icons.live_tv_outlined, 'label': 'Live TV', 'view': 'live'},
    ];
    return Container(
      width: compact ? 66 : 220,
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.symmetric(vertical: 18, horizontal: compact ? 8 : 14),
      decoration: BoxDecoration(
        color: _kinoCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_florist, color: _kinoGreen, size: compact ? 20 : 24),
              if (!compact) ...[
                const SizedBox(width: 8),
                const Text(
                  'FLIXAM',
                  style: TextStyle(
                    color: _kinoText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 26),
          if (!compact)
            const Padding(
              padding: EdgeInsets.only(left: 8, bottom: 8),
              child: Text('MENÜ',
                  style: TextStyle(
                      color: _kinoMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4)),
            ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: menu.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (ctx, i) {
                final e = menu[i];
                final active = e['label'] == 'Filme';
                return TvFocusable(
                  onTap: () => vm.onNavigate(e['view'] as String),
                  builder: (focused) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                    decoration: BoxDecoration(
                      color: active || focused
                          ? _kinoGreen.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(e['icon'] as IconData,
                            size: 18,
                            color: active || focused ? _kinoGreen : _kinoMuted),
                        if (!compact) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              e['label'] as String,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: active || focused
                                      ? _kinoText
                                      : _kinoMuted,
                                  fontSize: 12,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (!compact) ...[
            const Padding(
              padding: EdgeInsets.only(left: 8, top: 10, bottom: 8),
              child: Text('SYSTEM',
                  style: TextStyle(
                      color: _kinoMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4)),
            ),
            _sideItem(Icons.settings_outlined, 'Einstellungen', vm.onSettings),
            _sideItem(Icons.person_outline, 'Profil', vm.onSettings),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _kinoGreen.withValues(alpha: 0.22),
                    Colors.transparent,
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Text('Flixam',
                          style: TextStyle(
                              color: _kinoText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      Spacer(),
                      Text('Premium',
                          style: TextStyle(color: _kinoGreen, fontSize: 9)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text('Alle Quellen, ein Player.',
                      style: TextStyle(color: _kinoMuted, fontSize: 9)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sideItem(IconData icon, String label, VoidCallback onTap) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 18, color: focused ? _kinoGreen : _kinoMuted),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: focused ? _kinoText : _kinoMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _topBar(bool compact) {
    final vm = widget.vm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Filme',
                style: TextStyle(
                    color: _kinoText,
                    fontSize: compact ? 20 : 26,
                    fontWeight: FontWeight.w800)),
            const Spacer(),
            TvFocusable(
              onTap: () => vm.onNavigate('live'),
              builder: (focused) => Stack(
                alignment: Alignment.center,
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor:
                        focused ? _kinoGreen.withValues(alpha: 0.3) : _kinoCard,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.notifications_none, size: 18),
                      color: _kinoText,
                      onPressed: () => vm.onNavigate('live'),
                    ),
                  ),
                  const Positioned(
                    right: 10,
                    top: 9,
                    child: CircleAvatar(
                        radius: 3, backgroundColor: Colors.redAccent),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: compact ? 160 : 260,
              height: 38,
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(color: _kinoText, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Suche...',
                  hintStyle: const TextStyle(color: _kinoMuted, fontSize: 12),
                  prefixIcon: const Icon(Icons.search,
                      size: 17, color: _kinoMuted),
                  filled: true,
                  fillColor: _kinoCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(19),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (v) => vm.onSearch(v.trim()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final f in _filters)
              FilterChip(
                label: Text(f,
                    style: TextStyle(
                        fontSize: 11,
                        color: _filter == f ? _kinoBg : _kinoMuted)),
                selected: _filter == f,
                selectedColor: _kinoGreen,
                backgroundColor: _kinoCard,
                side: BorderSide.none,
                onSelected: (_) => setState(() {
                  if (f == 'A–Z') _asc = !_asc;
                  _filter = f;
                  _selected = 0;
                }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _carousel(List<Map<String, dynamic>> items, bool compact) {
    if (items.isEmpty) {
      return SizedBox(
        height: 250,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _kinoCard, borderRadius: BorderRadius.circular(18)),
          child: const Text('Keine Titel vorhanden.',
              style: TextStyle(color: _kinoMuted, fontSize: 12)),
        ),
      );
    }
    final cardW = compact ? 112.0 : 168.0;
    final cardH = compact ? 168.0 : 238.0;
    final step = compact ? 82.0 : 116.0;
    final height = compact ? 220.0 : 275.0;
    final selected = _selected.clamp(0, items.length - 1);

    // Weit entfernte Kacheln zuerst malen, die Mitte liegt oben.
    final visible = <int>[];
    for (var i = 0; i < items.length; i++) {
      if ((i - selected).abs() <= 5) visible.add(i);
    }
    visible.sort((a, b) =>
        (b - selected).abs().compareTo((a - selected).abs()));

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (ctx, con) {
          final mid = con.maxWidth / 2;
          return ClipRect(
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final i in visible)
                  Positioned(
                    left: mid + (i - selected) * step - cardW / 2,
                    top: 6 + (i - selected).abs() * 9.0,
                    child: _coverCard(items[i], i, selected, cardW, cardH),
                  ),
                Positioned(
                  left: 2,
                  top: height / 2 - 18,
                  child: _navArrow(Icons.arrow_back_ios_new,
                      () => _selectCover(selected - 1, items.length)),
                ),
                Positioned(
                  right: 2,
                  top: height / 2 - 18,
                  child: _navArrow(Icons.arrow_forward_ios,
                      () => _selectCover(selected + 1, items.length)),
                ),
                Positioned(
                  right: 50,
                  top: height / 2 - 26,
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: _addTile(items[selected]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _selectCover(int index, int length) {
    if (index < 0 || index >= length) return;
    setState(() => _selected = index);
  }

  Widget _navArrow(IconData icon, VoidCallback onTap) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => CircleAvatar(
        radius: 18,
        backgroundColor: focused
            ? _kinoGreen.withValues(alpha: 0.3)
            : Colors.black.withValues(alpha: 0.55),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon, size: 15, color: _kinoText),
        ),
      ),
    );
  }

  Widget _coverCard(Map<String, dynamic> item, int i, int selected,
      double w, double h) {
    final offset = i - selected;
    final active = offset == 0;
    final scale = offset == 0 ? 1.06 : (offset.abs() == 1 ? 0.86 : 0.74);
    final poster = item['poster_url']?.toString() ?? '';
    final title = item['title']?.toString() ?? '';

    return Opacity(
      opacity: offset.abs() >= 4 ? 0.62 : 1.0,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0015)
          ..rotateY((offset.clamp(-2, 2) * -0.16).toDouble()),
        child: Transform.scale(
          scale: scale,
          child: TvFocusable(
            autofocus: active,
            onTap: () => setState(() => _selected = i),
            builder: (focused) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: active || focused ? _kinoGreen : Colors.white12,
                  width: active || focused ? 2 : 1,
                ),
                boxShadow: active
                    ? const [BoxShadow(color: Color(0x99000000), blurRadius: 22)]
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  poster.isNotEmpty
                      ? Image.network(poster,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(color: _kinoCard))
                      : Container(
                          color: _kinoCard,
                          alignment: Alignment.center,
                          child: const Icon(Icons.movie_outlined,
                              color: _kinoGreen)),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Color(0xCC000000)],
                        stops: [0.55, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 7,
                    right: 7,
                    bottom: 6,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kinoText,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _addTile(Map<String, dynamic> item) {
    return TvFocusable(
      onTap: () => widget.vm.onOpenDetail(item),
      builder: (focused) => Container(
        decoration: BoxDecoration(
          color: focused ? _kinoGreen.withValues(alpha: 0.2) : _kinoCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Center(
          child: Icon(Icons.add,
              color: focused ? _kinoGreen : _kinoText, size: 26),
        ),
      ),
    );
  }

  Widget _details(Map<String, dynamic>? item, bool compact) {
    final vm = widget.vm;
    if (item == null) return const SizedBox.shrink();
    final title = item['title']?.toString() ?? '';
    final poster = item['poster_url']?.toString() ?? '';
    final overview = item['overview']?.toString() ?? '';
    final year = item['year']?.toString() ?? '';
    final rating = item['rating'];
    final genres = (item['genres'] as List?) ?? const [];
    final cast = (item['cast'] as List?) ?? const [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kinoCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: compact ? 100 : 180,
              height: compact ? 150 : 260,
              child: poster.isNotEmpty
                  ? Image.network(poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: _kinoBg))
                  : Container(
                      color: _kinoBg,
                      alignment: Alignment.center,
                      child: const Icon(Icons.movie_outlined,
                          color: _kinoGreen)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Filmdetails',
                        style: TextStyle(
                            color: _kinoText,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _kinoGreen,
                        side: const BorderSide(color: _kinoGreen),
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => vm.onOpenDetail(item),
                      icon: const Icon(Icons.open_in_new, size: 14),
                      label: const Text('Details', style: TextStyle(fontSize: 11)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kinoGreen,
                        foregroundColor: _kinoBg,
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => vm.onPlay(
                          item['url']?.toString() ?? '', title),
                      icon: const Icon(Icons.play_arrow, size: 14),
                      label: const Text('Abspielen',
                          style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _kinoText,
                            fontSize: 22,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (rating != null)
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department,
                              color: Colors.deepOrange, size: 16),
                          Text(rating.toString(),
                              style: const TextStyle(
                                  color: _kinoText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final g in genres.take(3))
                      Chip(
                        label: Text(g.toString(),
                            style: const TextStyle(fontSize: 10)),
                        backgroundColor: _kinoGreen.withValues(alpha: 0.18),
                        side: BorderSide.none,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    if (year.isNotEmpty)
                      Chip(
                        label: Text(year,
                            style: const TextStyle(fontSize: 10)),
                        backgroundColor: Colors.white.withValues(alpha: 0.07),
                        side: BorderSide.none,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  overview.isEmpty ? 'Keine Beschreibung vorhanden.' : overview,
                  maxLines: compact ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: _kinoMuted, fontSize: 12, height: 1.45),
                ),
                const SizedBox(height: 12),
                if (cast.isEmpty)
                  TextButton.icon(
                    onPressed: () => vm.onOpenDetail(item),
                    icon: const Icon(Icons.people_outline, size: 15),
                    label: const Text('Besetzung in der Detailansicht',
                        style: TextStyle(fontSize: 11)),
                  )
                else
                  SizedBox(
                    height: 70,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: cast.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        final c = cast[i] as Map<String, dynamic>;
                        final img = c['profile_url']?.toString() ?? '';
                        return Column(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: _kinoBg,
                              backgroundImage: img.isNotEmpty
                                  ? NetworkImage(img)
                                  : null,
                              child: img.isEmpty
                                  ? const Icon(Icons.person_outline, size: 18)
                                  : null,
                            ),
                            const SizedBox(height: 4),
                            Text(c['name']?.toString() ?? '',
                                style: const TextStyle(
                                    color: _kinoText, fontSize: 9)),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 16),
            SizedBox(
              width: 190,
              child: Column(
                children: [
                  _statCard(rating?.toString() ?? '–', 'TMDB', 'Bewertung'),
                  const SizedBox(height: 10),
                  _statCard((vm.heroSources?.length ?? 0).toString(), 'Quellen',
                      'Hero-Quellen'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: _kinoGreen, size: 13),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          vm.heroSourcesLoading
                              ? 'Quellen werden geladen'
                              : 'Verfügbarkeit geprüft',
                          style: const TextStyle(
                              color: _kinoMuted, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statCard(String value, String extra, String label) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kinoBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: _kinoMuted, fontSize: 10)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value,
                  style: const TextStyle(
                      color: _kinoText,
                      fontSize: 24,
                      fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              Text(extra,
                  style: const TextStyle(color: _kinoGreen, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}
