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
  final Map<String, Map<String, dynamic>> _detailCache = {};
  final Map<String, List<Map<String, String>>> _sourceCache = {};
  Map<String, dynamic>? _loadedDetails;
  List<Map<String, String>>? _loadedSources;
  bool _detailLoading = false;
  String? _detailTitle;
  String? _scheduledTitle;
  bool _overviewExpanded = false;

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
    if (item != null) {
      final title = item['title']?.toString() ?? '';
      if (title.isNotEmpty && _scheduledTitle != title) {
        _scheduledTitle = title;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scheduledTitle == title) _loadDetailInfo(item);
        });
      }
    }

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

  Future<void> _loadDetailInfo(Map<String, dynamic> item) async {
    final vm = widget.vm;
    final title = item['title']?.toString() ?? '';
    if (title.isEmpty) return;
    setState(() {
      _detailTitle = title;
      _loadedDetails = _detailCache[title];
      _loadedSources = _sourceCache[title];
      _detailLoading = _loadedDetails == null;
    });
    final details = await vm.loadDetails(item);
    final sources = await vm.loadSources(title);
    if (!mounted || _detailTitle != title) return;
    setState(() {
      _detailCache[title] = details;
      _sourceCache[title] = sources;
      _loadedDetails = details;
      _loadedSources = sources;
      _detailLoading = false;
    });
  }

  Widget _details(Map<String, dynamic>? item, bool compact) {
    final vm = widget.vm;
    if (item == null) return const SizedBox.shrink();
    final title = item['title']?.toString() ?? '';
    final ready = _detailTitle == title && !_detailLoading;
    final d = _detailTitle == title
        ? (_loadedDetails ?? const <String, dynamic>{})
        : const <String, dynamic>{};
    final sources = _detailTitle == title ? _loadedSources : null;
    final poster = item['poster_url']?.toString() ?? '';
    final tagline = d['tagline']?.toString() ?? '';
    final overview = (d['overview']?.toString() ?? '').isNotEmpty
        ? d['overview'].toString()
        : item['overview']?.toString() ?? '';
    final genres = (d['genres'] as List?) ?? (item['genres'] as List?) ?? const [];
    final year = (d['year']?.toString() ?? item['year']?.toString() ?? '');
    final runtime = (d['runtime'] as num?)?.toInt() ?? 0;
    final rating = d['rating'] ?? item['rating'];
    final cast = (d['cast'] as List?) ?? const [];
    final seasons = (d['seasons'] as List?) ?? const [];
    final trailer = d['trailer']?.toString() ?? '';
    final favorite = vm.isFavorite(item);
    final seen = vm.isSeen(item);
    final myRating = vm.ratingFor(title);
    final note = vm.noteFor(title);
    final noteCtrl = TextEditingController(text: note);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kinoCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: compact ? 100 : 170,
                    height: compact ? 150 : 250,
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
                            label: const Text('Vollansicht',
                                style: TextStyle(fontSize: 11)),
                          ),
                          const SizedBox(width: 8),
                          if (trailer.isNotEmpty)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _kinoGreen,
                                side: const BorderSide(color: _kinoGreen),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => vm.onTrailer(trailer, title),
                              icon: const Icon(Icons.movie_outlined, size: 14),
                              label: const Text('Trailer',
                                  style: TextStyle(fontSize: 11)),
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
                      const SizedBox(height: 12),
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
                      if (tagline.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(tagline,
                            style: const TextStyle(
                                color: _kinoMuted,
                                fontSize: 11,
                                fontStyle: FontStyle.italic)),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (year.isNotEmpty) _metaChip(year),
                          if (runtime > 0) _metaChip(_duration(runtime)),
                          if (d['fsk']?.toString().isNotEmpty ?? false)
                            _metaChip(d['fsk'].toString()),
                          if (rating != null) _metaChip('★ $rating'),
                          if (d['media_type'] == 'tv' ||
                              item['media_type'] == 'tv')
                            _metaChip('Serie'),
                          if (d['status']?.toString().isNotEmpty ?? false)
                            _metaChip(d['status'].toString()),
                          ...genres.map((g) => _metaChip(g.toString())),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_detailLoading)
                        const LinearProgressIndicator(minHeight: 2)
                      else if (!ready)
                        const Text('Details werden geladen …',
                            style:
                                TextStyle(color: _kinoMuted, fontSize: 10)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _kSection('Handlung'),
            Text(
              overview.isEmpty ? 'Keine Beschreibung vorhanden.' : overview,
              maxLines: _overviewExpanded ? null : (compact ? 3 : 4),
              overflow:
                  _overviewExpanded ? null : TextOverflow.ellipsis,
              style: const TextStyle(
                  color: _kinoMuted, fontSize: 12, height: 1.45),
            ),
            GestureDetector(
              onTap: () =>
                  setState(() => _overviewExpanded = !_overviewExpanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _overviewExpanded ? 'Weniger anzeigen' : 'Mehr anzeigen',
                  style: const TextStyle(
                      color: _kinoGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _kSection('Besetzung (${cast.length})'),
            if (cast.isEmpty)
              const Text('Keine Besetzung vorhanden.',
                  style: TextStyle(color: _kinoMuted, fontSize: 11))
            else
              _castStrip(cast),
            const SizedBox(height: 16),
            _kSection('Quellen'),
            if (sources == null)
              const Text('Quellen werden geprüft …',
                  style: TextStyle(color: _kinoMuted, fontSize: 11))
            else if (sources.isEmpty)
              const Text('Keine Quelle gefunden.',
                  style: TextStyle(color: Colors.orange, fontSize: 11))
            else
              Wrap(
                spacing: 6,
                children: [
                  for (final src in sources)
                    ActionChip(
                      label: Text(src['label'] ?? '',
                          style: const TextStyle(fontSize: 10)),
                      onPressed: (src['url']?.isNotEmpty ?? false)
                          ? () => vm.onHeroPlay(
                              item, src['url'], src['label'])
                          : null,
                    ),
                ],
              ),
            const SizedBox(height: 16),
            _kSection('Meine Sammlung'),
            _personalRow(item, title, myRating, favorite, seen, noteCtrl, vm),
            const SizedBox(height: 16),
            _kSection('Details'),
            _infoGrid(d, item, runtime),
            if (seasons.isNotEmpty) ...[
              const SizedBox(height: 16),
              _kSection('Staffeln & Folgen'),
              for (final raw in seasons) _seasonCard(raw, vm),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _duration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '$h h $m min' : '$m min';
  }

  Widget _metaChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _kinoGreen.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kinoGreen.withValues(alpha: 0.4)),
      ),
      child: Text(text,
          style: const TextStyle(color: _kinoGreen, fontSize: 10)),
    );
  }

  Widget _kSection(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(width: 3, height: 15, color: _kinoGreen),
          const SizedBox(width: 8),
          Text(text,
              style: const TextStyle(
                  color: _kinoText,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _castStrip(List<dynamic> cast) {
    final vm = widget.vm;
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cast.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (ctx, i) {
          final c = (cast[i] as Map).cast<String, dynamic>();
          final img = c['profile_url']?.toString() ?? '';
          return TvFocusable(
            onTap: () => vm.onCastTap(c),
            builder: (focused) => Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: _kinoBg,
                  backgroundImage: img.isNotEmpty ? NetworkImage(img) : null,
                  child: img.isEmpty
                      ? const Icon(Icons.person_outline, color: _kinoGreen)
                      : null,
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(c['name']?.toString() ?? '',
                        style: const TextStyle(
                            color: _kinoText,
                            fontSize: 10,
                            fontWeight: FontWeight.w600)),
                    Text(c['character']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _kinoMuted, fontSize: 9)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _personalRow(
    Map<String, dynamic> item,
    String title,
    int myRating,
    bool favorite,
    bool seen,
    TextEditingController noteCtrl,
    HomeVm vm,
  ) {
    final tags = noteCtrl.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i von 5 Sternen',
                padding: EdgeInsets.zero,
                icon: Icon(
                  i <= myRating ? Icons.star : Icons.star_border,
                  color: _kinoGreen,
                  size: 24,
                ),
                onPressed: () => vm.setRating(title, i),
              ),
            const SizedBox(width: 10),
            IconButton(
              tooltip: favorite ? 'Favorit entfernen' : 'Favorit',
              padding: EdgeInsets.zero,
              onPressed: () => vm.toggleFavorite(item),
              icon: Icon(
                favorite ? Icons.favorite : Icons.favorite_border,
                color: favorite ? _kinoGreen : _kinoMuted,
              ),
            ),
            IconButton(
              tooltip: seen ? 'Ungesehen' : 'Gesehen',
              padding: EdgeInsets.zero,
              onPressed: () => vm.toggleSeen(item),
              icon: Icon(
                seen ? Icons.check_circle : Icons.check_circle_outline,
                color: seen ? _kinoGreen : _kinoMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: noteCtrl,
          maxLines: 2,
          style: const TextStyle(color: _kinoText, fontSize: 12),
          decoration: InputDecoration(
            hintText: 'Eigene Notiz, z. B. sehr brutal',
            hintStyle: const TextStyle(color: _kinoMuted, fontSize: 11),
            filled: true,
            fillColor: _kinoBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: (v) => vm.setNote(title, v),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            'Sehr brutal', 'Brutal', 'Gruselig', 'Lustig', 'Empfehlenswert'
          ].map((tag) {
            final active = tags.contains(tag);
            return FilterChip(
              label: Text(tag,
                  style: const TextStyle(fontSize: 10)),
              selected: active,
              selectedColor: _kinoGreen.withValues(alpha: 0.25),
              backgroundColor: _kinoBg,
              side: BorderSide.none,
              onSelected: (_) {
                final next = tags.toList();
                if (next.contains(tag)) {
                  next.remove(tag);
                } else {
                  next.add(tag);
                }
                final value = next.join(', ');
                noteCtrl.text = value;
                vm.setNote(title, value);
                setState(() {});
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _infoGrid(
      Map<String, dynamic> d, Map<String, dynamic> item, int runtime) {
    final rows = <MapEntry<String, String>>[];
    void add(String label, dynamic value) {
      final text = value?.toString().trim() ?? '';
      if (text.isEmpty || text == '–') return;
      rows.add(MapEntry(label, text));
    }

    add('Originaltitel', d['original_title']);
    add('Erscheinungsdatum', d['release_date']);
    add('Laufzeit', runtime > 0 ? _duration(runtime) : null);
    add('FSK', d['fsk']);
    add('Genres', (d['genres'] as List?)?.join(', '));
    add('Regie', d['director']);
    add('Drehbuch', d['writer']);
    add('Produktion', (d['production_companies'] as List?)?.join(', '));
    add('Länder', (d['production_countries'] as List?)?.join(', '));
    add('Sprachen', (d['spoken_languages'] as List?)?.join(', '));
    add('Status', d['status']);
    add('Staffeln', d['number_of_seasons']);
    add('Folgen', d['number_of_episodes']);
    add('TMDB-ID', d['id']);
    add('IMDb', d['imdb_id']);

    return LayoutBuilder(
      builder: (ctx, con) {
        final two = con.maxWidth > 800;
        final left = <Widget>[];
        final right = <Widget>[];
        for (var i = 0; i < rows.length; i++) {
          (i.isEven ? left : right)
              .add(_infoLine(rows[i].key, rows[i].value));
        }
        if (two) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: left)),
              const SizedBox(width: 20),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: right)),
            ],
          );
        }
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [...left, ...right]);
      },
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(color: _kinoMuted, fontSize: 10))),
          Expanded(
            child: Text(value,
                style: const TextStyle(color: _kinoText, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _seasonCard(dynamic raw, HomeVm vm) {
    final season = (raw as Map).cast<String, dynamic>();
    final no = (season['season'] as num?)?.toInt() ?? 0;
    final episodes = (season['episodes'] as List?) ?? const [];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _kinoBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: ExpansionTile(
        initiallyExpanded: no == 1,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        title: Text('Staffel $no – ${season['name']?.toString() ?? ''}',
            style: const TextStyle(
                color: _kinoText, fontSize: 12, fontWeight: FontWeight.w600)),
        subtitle: Text('${episodes.length} Folgen',
            style: const TextStyle(color: _kinoMuted, fontSize: 10)),
        children: [
          for (var ei = 0; ei < episodes.length; ei++)
            ListTile(
              dense: true,
              title: Text(
                'E${(((episodes[ei] as Map)['episode'] as num?)?.toInt() ?? 0).toString().padLeft(2, '0')} · '
                '${episodes[ei]['title']?.toString() ?? ''}',
                style: const TextStyle(color: _kinoText, fontSize: 11),
              ),
              subtitle: Text(episodes[ei]['air_date']?.toString() ?? '',
                  style: const TextStyle(color: _kinoMuted, fontSize: 9)),
              trailing: IconButton(
                icon: const Icon(Icons.play_circle_fill,
                    color: _kinoGreen, size: 22),
                onPressed: () => vm.onPlayEpisode(
                  Map<String, dynamic>.from(episodes[ei] as Map),
                  episodes
                      .skip(ei + 1)
                      .map((x) => Map<String, dynamic>.from(x as Map))
                      .toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

}
