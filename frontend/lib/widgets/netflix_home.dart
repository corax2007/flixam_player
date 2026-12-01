import 'package:flutter/material.dart';
import 'home_variants.dart';
import 'tv_focusable.dart';

const _nfRed = Color(0xFFE50914);
const _nfBg = Color(0xFF0B0B0B);
const _nfText = Color(0xFFF5F5F1);
const _nfMuted = Color(0xFF9B9B9B);
const _nfGray = Color(0xFF6D6D6E);

/// Home-Variante „Netflix“: schwarze Bühne mit roten Akzenten, großer
/// Titel-Hero links, überlappendem Poster-Karussell und Reihen darunter.
/// Verwendet ausschließlich Daten und Aktionen der bestehenden Startseite.
class NetflixHomeView extends StatefulWidget {
  final HomeVm vm;
  const NetflixHomeView({super.key, required this.vm});

  @override
  State<NetflixHomeView> createState() => _NetflixHomeViewState();
}

class _NetflixHomeViewState extends State<NetflixHomeView> {
  int _hero = 0;
  int _fan = 0;
  String _filter = ''; // '', 'movie', 'tv'

  static const _navEntries = <Map<String, String>>[
    {'label': 'Startseite', 'view': 'home'},
    {'label': 'Filme', 'view': 'movie'},
    {'label': 'Serien', 'view': 'tv'},
    {'label': 'Neue Serien', 'view': 'series'},
    {'label': 'Meine Liste', 'view': 'favorites'},
    {'label': 'Live TV', 'view': 'live'},
    {'label': 'Einstellungen', 'view': 'settings'},
  ];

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

  bool _matchFilter(Map<String, dynamic> item) {
    if (_filter.isEmpty) return true;
    return item['media_type']?.toString() == _filter;
  }

  List<Map<String, dynamic>> _allItems() {
    final out = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final section in ((widget.vm.data?['sections'] as List?) ?? [])) {
      if (section is! Map) continue;
      for (final raw in ((section['items'] as List?) ?? [])) {
        if (raw is! Map) continue;
        final item = raw.cast<String, dynamic>();
        final title = item['title']?.toString() ?? '';
        if (title.isEmpty || seen.contains(title)) continue;
        if (!_matchFilter(item)) continue;
        seen.add(title);
        out.add(item);
      }
    }
    return out;
  }

  /// Reihen der Startseite: Fortsetzen, Meine Liste und die Abschnitte.
  List<Map<String, dynamic>> _rows() {
    final vm = widget.vm;
    final rows = <Map<String, dynamic>>[];
    if (_filter.isEmpty && vm.resume.isNotEmpty) {
      rows.add({'title': 'Fortsetzen', 'items': vm.resume, 'kind': 'resume'});
    }
    if (_filter.isEmpty && vm.favorites.isNotEmpty) {
      rows.add({'title': 'Meine Liste', 'items': vm.favorites, 'kind': 'list'});
    }
    for (final section in ((vm.data?['sections'] as List?) ?? [])) {
      if (section is! Map) continue;
      final title = section['title']?.toString() ?? '';
      final items = ((section['items'] as List?) ?? [])
          .whereType<Map>()
          .map((raw) => raw.cast<String, dynamic>())
          .where((it) =>
              (it['title']?.toString() ?? '').isNotEmpty && _matchFilter(it))
          .toList();
      if (title.isEmpty || items.isEmpty) continue;
      rows.add({'title': title, 'items': items, 'kind': 'section'});
    }
    return rows.take(8).toList();
  }

  void _selectHero(int index) {
    final heroes = _heroes();
    if (heroes.isEmpty) return;
    _hero = index % heroes.length;
    if (_hero < 0) _hero += heroes.length;
    widget.vm.onHeroChanged(heroes[_hero]);
    setState(() {});
  }

  void _navTap(String view) {
    if (view == 'settings') {
      widget.vm.onSettings();
      return;
    }
    if (view == 'movie' || view == 'tv') {
      setState(() => _filter = view);
      return;
    }
    setState(() => _filter = '');
    widget.vm.onNavigate(view);
  }

  bool _navActive(Map<String, String> entry) {
    final view = entry['view']!;
    if (view == 'movie' || view == 'tv') return _filter == view;
    if (view == 'home') return _filter.isEmpty;
    return widget.vm.activeView == view;
  }

  void _openSearch() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF181818),
        title: const Text('Suche',
            style: TextStyle(color: _nfText, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: _nfText),
          decoration: const InputDecoration(
            hintText: 'Titel suchen …',
            hintStyle: TextStyle(color: _nfMuted),
          ),
          onSubmitted: (value) {
            Navigator.pop(ctx);
            final q = value.trim();
            if (q.isNotEmpty) widget.vm.onSearch(q);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen',
                style: TextStyle(color: _nfMuted)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    if (vm.loading && vm.data == null) {
      return Container(
        color: _nfBg,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _nfRed),
      );
    }

    final heroes = _heroes();
    if (_hero >= heroes.length) _hero = 0;
    final hero = heroes[_hero];
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final rows = _rows();

    return Container(
      color: _nfBg,
      child: SafeArea(
        child: Column(
          children: [
            _topBar(wide),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heroStage(hero, wide),
                    const SizedBox(height: 6),
                    _fanRow(),
                    const SizedBox(height: 10),
                    for (final row in rows)
                      _posterRow(
                        row['title'] as String,
                        (row['items'] as List).cast<Map<String, dynamic>>(),
                        row['kind'] as String? ?? 'section',
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────────── Kopfzeile

  Widget _topBar(bool wide) {
    return Container(
      height: 62,
      padding: EdgeInsets.symmetric(horizontal: wide ? 44 : 18),
      color: Colors.black,
      child: Row(
        children: [
          const Text(
            'FLIXAM',
            style: TextStyle(
              color: _nfRed,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(width: 34),
          if (wide)
            for (final entry in _navEntries) _navItem(entry)
          else
            IconButton(
              tooltip: 'Menü',
              onPressed: () => widget.vm.onNavigate('home'),
              icon: const Icon(Icons.menu, color: _nfText),
            ),
          const Spacer(),
          IconButton(
            tooltip: 'Suche',
            onPressed: _openSearch,
            icon: const Icon(Icons.search, color: _nfText, size: 22),
          ),
          IconButton(
            tooltip: 'Live TV',
            onPressed: () => widget.vm.onNavigate('live'),
            icon: const Icon(Icons.notifications_none,
                color: _nfText, size: 22),
          ),
          const SizedBox(width: 8),
          TvFocusable(
            onTap: () => widget.vm.onSettings(),
            builder: (focused) => Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _nfRed,
                border: focused ? Border.all(color: Colors.white) : null,
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(Map<String, String> entry) {
    final active = _navActive(entry);
    return Padding(
      padding: const EdgeInsets.only(right: 22),
      child: TvFocusable(
        onTap: () => _navTap(entry['view']!),
        builder: (focused) => Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              entry['label']!,
              style: TextStyle(
                color: active || focused ? _nfText : _nfMuted,
                fontSize: 13.5,
                fontWeight: active || focused ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 5),
            Container(
              height: 3,
              width: active ? 26 : (focused ? 26 : 0),
              decoration: BoxDecoration(
                color: _nfRed,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────────── Hero

  Widget _heroStage(Map<String, dynamic> hero, bool wide) {
    final vm = widget.vm;
    final title = hero['title']?.toString() ?? 'Flixam';
    final backdrop = hero['backdrop_url']?.toString() ?? '';
    final overview = hero['overview']?.toString() ?? '';
    final src = (vm.heroSources != null && vm.heroSources!.isNotEmpty)
        ? vm.heroSources!.first
        : null;
    final resumeSecs = vm.positionFor(title);
    final listed = vm.isFavorite(hero);

    return SizedBox(
      width: double.infinity,
      height: wide ? 460 : 360,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (backdrop.isNotEmpty)
            Image.network(
              backdrop,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              errorBuilder: (_, _, _) => Container(color: _nfBg),
            )
          else
            Container(color: _nfBg),
          // Weicher Übergang von der Bildhälfte in die schwarze Bühne.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  _nfBg,
                  _nfBg,
                  Color(0xB30B0B0B),
                  Color(0x000B0B0B),
                ],
                stops: [0.0, 0.34, 0.6, 0.98],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x000B0B0B), Color(0x000B0B0B), _nfBg],
                stops: [0.55, 0.78, 1.0],
              ),
            ),
          ),
          Positioned(
            left: wide ? 46 : 20,
            top: wide ? 46 : 28,
            right: 24,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _nfText,
                      fontSize: wide ? 44 : 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _metaRow(hero),
                  if (overview.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      overview,
                      maxLines: wide ? 4 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD9D9D9),
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _nfRed,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 26, vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                          elevation: 2,
                        ),
                        onPressed: () => vm.onHeroPlay(
                            hero, src?['url'], src?['label']),
                        icon: const Icon(Icons.play_arrow, size: 22),
                        label: Text(
                          resumeSecs > 30 ? 'Fortsetzen' : 'Abspielen',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _nfGray,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        ),
                        onPressed: () => vm.toggleFavorite(hero),
                        icon: Icon(
                          listed ? Icons.check : Icons.add,
                          size: 20,
                        ),
                        label: const Text(
                          'Meine Liste',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _nfText,
                          side: const BorderSide(color: Colors.white38),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        ),
                        onPressed: () => vm.onOpenDetail(hero),
                        child: const Text(
                          'Infos',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: wide ? 46 : 20,
            bottom: 44,
            child: Row(
              children: [
                _heroArrow(Icons.arrow_back_ios_new,
                    () => _selectHero(_hero - 1), false),
                const SizedBox(width: 10),
                _heroArrow(Icons.arrow_forward_ios,
                    () => _selectHero(_hero + 1), true),
              ],
            ),
          ),
          if (vm.heroSourcesLoading)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SizedBox(
                  height: 2,
                  child: LinearProgressIndicator(color: _nfRed)),
            ),
        ],
      ),
    );
  }

  Widget _metaRow(Map<String, dynamic> hero) {
    final vm = widget.vm;
    final year = hero['year']?.toString() ?? '';
    final genres = ((hero['genres'] as List?) ?? [])
        .map((g) => g.toString())
        .where((g) => g.isNotEmpty)
        .take(3)
        .toList();
    final ratingRaw = hero['rating'];
    final rating = ratingRaw is num ? ratingRaw.toDouble() : 0.0;
    final stars = rating <= 0 ? 0 : (rating / 2).round().clamp(0, 5);
    final runtime = hero['runtime'];
    String runtimeText = '';
    if (runtime is num && runtime > 0) {
      final m = runtime.toInt();
      runtimeText = m >= 60 ? '${m ~/ 60}h ${m % 60}m' : '${m}m';
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (stars > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
            for (var i = 0; i < 5; i++)
              Icon(
                i < stars ? Icons.star : Icons.star_border,
                color: _nfRed,
                size: 16,
              ),
          ],
        ),
        if (year.isNotEmpty)
          Text(year,
              style: const TextStyle(
                  color: _nfText, fontSize: 13, fontWeight: FontWeight.w600)),
        if (genres.isNotEmpty)
          Text(genres.join(', '),
              style: const TextStyle(color: _nfMuted, fontSize: 13)),
        if (runtimeText.isNotEmpty)
          Text(runtimeText,
              style: const TextStyle(color: _nfMuted, fontSize: 13)),
        if (vm.ratingFor(hero['title']?.toString() ?? '') > 0)
          Text(
            '★ ${vm.ratingFor(hero['title']?.toString() ?? '')}/5',
            style: const TextStyle(color: _nfRed, fontSize: 13),
          ),
      ],
    );
  }

  Widget _heroArrow(IconData icon, VoidCallback onTap, bool primary) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary
              ? _nfRed
              : Colors.black.withValues(alpha: 0.65),
          border: Border.all(
              color: focused ? Colors.white : Colors.transparent, width: 2),
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon,
              size: 16,
              color: primary ? Colors.white : Colors.white70),
        ),
      ),
    );
  }

  // ───────────────────────────── Poster-Karussell (überlappend)

  List<Map<String, dynamic>> _fanItems() {
    final items = _allItems()
        .where((it) => (it['poster_url']?.toString() ?? '').isNotEmpty)
        .take(12)
        .toList();
    return items;
  }

  Widget _fanRow() {
    final items = _fanItems();
    if (items.isEmpty) return const SizedBox.shrink();
    if (_fan >= items.length) _fan = items.length - 1;

    const cardW = 152.0;
    const step = 106.0;

    return SizedBox(
      height: 284,
      child: LayoutBuilder(
        builder: (ctx, con) {
          final mid = con.maxWidth / 2;
          final offsets = <int>[];
          for (var o = -3; o <= 3; o++) {
            final i = _fan + o;
            if (i >= 0 && i < items.length) offsets.add(o);
          }
          // Am Anfang der Reihe links bündig ausrichten, damit keine
          // leere Fläche in der Mitte stehen bleibt.
          final oMin = offsets.first;
          final shift = oMin > -3
              ? 44.0 - (mid + oMin * step - cardW / 2)
              : 0.0;
          return ClipRect(
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final o in offsets)
                  Positioned(
                    left: mid + o * step - cardW / 2 + shift,
                    top: 14 + o.abs() * 8.0,
                    child: _fanCard(items[_fan + o], o),
                  ),
                Positioned(
                  left: con.maxWidth - 116,
                  bottom: 4,
                  child: Row(
                    children: [
                      _fanArrow(Icons.arrow_back_ios_new,
                          () => _moveFan(-1), false),
                      const SizedBox(width: 8),
                      _fanArrow(Icons.arrow_forward_ios,
                          () => _moveFan(1), true),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _moveFan(int delta) {
    final items = _fanItems();
    if (items.isEmpty) return;
    final next = (_fan + delta).clamp(0, items.length - 1);
    setState(() => _fan = next);
  }

  Widget _fanCard(Map<String, dynamic> item, int offset) {
    final vm = widget.vm;
    final poster = item['poster_url']?.toString() ?? '';
    final scale = offset == 0
        ? 1.2
        : (offset.abs() == 1 ? 0.95 : (offset.abs() == 2 ? 0.82 : 0.72));
    final active = offset == 0;

    return Opacity(
      opacity: offset.abs() >= 3 ? 0.55 : 1.0,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateY((offset.clamp(-3, 3) * -0.14).toDouble()),
        child: Transform.scale(
          scale: scale,
          child: TvFocusable(
            onTap: () {
              setState(() => _fan = _fan + offset);
              vm.onOpenDetail(item);
            },
            builder: (focused) => Container(
              width: 152,
              height: 216,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: active || focused ? _nfRed : Colors.white24,
                  width: active || focused ? 2 : 1,
                ),
                boxShadow: active
                    ? const [
                        BoxShadow(
                            color: Color(0x99000000),
                            blurRadius: 24,
                            offset: Offset(0, 10)),
                      ]
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: poster.isNotEmpty
                  ? Image.network(poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _posterFallback())
                  : _posterFallback(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fanArrow(IconData icon, VoidCallback onTap, bool primary) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary ? _nfRed : Colors.black.withValues(alpha: 0.7),
          border: Border.all(
              color: focused ? Colors.white : Colors.white24, width: 2),
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon,
              size: 15, color: primary ? Colors.white : Colors.white70),
        ),
      ),
    );
  }

  // ───────────────────────────── Reihen

  Widget _posterRow(
      String title, List<Map<String, dynamic>> items, String kind) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(
        top: 14,
        left: kind == 'section' ? 44 : 44,
        right: 44,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 4, height: 17, color: _nfRed),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _nfText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (ctx, i) => _posterCard(items[i], kind),
            ),
          ),
        ],
      ),
    );
  }

  Widget _posterCard(Map<String, dynamic> item, String kind) {
    final vm = widget.vm;
    final title = item['title']?.toString() ?? '';
    final poster = item['poster_url']?.toString() ?? '';
    final year = item['year']?.toString() ?? '';

    return TvFocusable(
      onTap: () {
        // In der Fortsetzen-Reihe startet ein Klick direkt an der
        // gespeicherten Stelle, sonst öffnet er die Detailseite.
        if (kind == 'resume') {
          vm.onPlay(item['url']?.toString() ?? '', title, resume: true);
        } else {
          vm.onOpenDetail(item);
        }
      },
      onLongPress: () => vm.onDownload(item),
      builder: (focused) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 122,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: focused ? _nfRed : Colors.transparent,
            width: 2,
          ),
          boxShadow: focused
              ? const [
                  BoxShadow(
                      color: Color(0x66E50914),
                      blurRadius: 16,
                      offset: Offset(0, 6)),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 186,
          child: Stack(
            fit: StackFit.expand,
            children: [
              poster.isNotEmpty
                  ? Image.network(poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _posterFallback())
                  : _posterFallback(),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                    stops: [0.5, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: 7,
                right: 7,
                bottom: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _nfText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (year.isNotEmpty)
                      Text(
                        year,
                        style:
                            const TextStyle(color: _nfMuted, fontSize: 9),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: const Color(0xFF161616),
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: Colors.white24),
    );
  }
}
