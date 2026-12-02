import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home_variants.dart';
import 'tv_focusable.dart';

// ── Design-Tokens (Netflix-inspiriertes Flixam-Redesign) ─────────────
const _nfRed = Color(0xFFE50914); // FLIXAM-Rot (Akzent)
const _nfBg = Color(0xFF0B0B0B); // Hintergrund
const _nfSurface = Color(0xFF171717); // Surface
const _nfElevated = Color(0xFF222222); // Elevated Surface
const _nfText = Color(0xFFFFFFFF); // Text primär
const _nfMuted = Color(0xFFB3B3B3); // Text sekundär
const _nfGray = Color(0xFF6D6D6E);

/// Home-Variante „Netflix“: filminspirierte Startseite mit großer
/// Hero-Bühne, klassischen Poster-Reihen und roten Akzenten.
/// Verwendet ausschließlich Daten und Aktionen der bestehenden Startseite.
class NetflixHomeView extends StatefulWidget {
  final HomeVm vm;
  const NetflixHomeView({super.key, required this.vm});

  @override
  State<NetflixHomeView> createState() => _NetflixHomeViewState();
}

class _NetflixHomeViewState extends State<NetflixHomeView>
    with SingleTickerProviderStateMixin {
  int _hero = 0;
  int _fan = 0;
  String _fanKey = ''; // Identitaet der Auswahl ueber Datenchargen hinweg
  Map<String, dynamic>? _selectedHero; // Hero folgt dem Carousel
  String _filter = ''; // '', 'movie', 'tv'
  bool _navSolid = false;

  // ── Zentriertes Poster-Karussell ────────────────────────────────
  // Ein einziger Controller fuer die kontinuierliche Position (als
  // Gleitkomma-Index), damit die Mitte bei jeder Bewegung exakt fixiert bleibt.
  late final AnimationController _fanSlide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  late final CurvedAnimation _fanCurve = CurvedAnimation(
    parent: _fanSlide,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeOutCubic,
  );
  double _fanFrom = 0;
  double _fanTo = 0;
  final FocusNode _fanFocus = FocusNode(debugLabel: 'flixam-fan-carousel');

  double get _fanPosition => _fanFrom + (_fanTo - _fanFrom) * _fanCurve.value;

  @override
  void initState() {
    super.initState();
    _fanSlide.value = 1;
  }

  static String _itemKey(Map<String, dynamic> item) =>
      (item['title']?.toString() ?? '').trim().toLowerCase();

  @override
  void didUpdateWidget(covariant NetflixHomeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Datenwechsel: Auswahl anhand des Titels wiederfinden, ohne Duplikate
    // und ohne die Animation zu stoeren (Nachladen bewahrt die Auswahl).
    final items = _fanItems();
    if (items.isEmpty) return;
    if (_fanKey.isEmpty) _fanKey = _itemKey(items[0]);
    final idx = items.indexWhere((e) => _itemKey(e) == _fanKey);
    if (idx >= 0) {
      if (idx != _fan) {
        _fan = idx;
        _fanFrom = _fanTo = idx.toDouble();
        _fanSlide.value = 1;
      }
      _selectedHero = items[idx];
    } else {
      _fan = items.length - 1;
      _fanKey = _itemKey(items[_fan]);
      _fanFrom = _fanTo = _fan.toDouble();
      _fanSlide.value = 1;
      _selectedHero = items[_fan];
    }
  }

  @override
  void dispose() {
    _fanCurve.dispose();
    _fanSlide.dispose();
    _fanFocus.dispose();
    super.dispose();
  }

  static const _navEntries = <Map<String, String>>[
    {'label': 'Startseite', 'view': 'home'},
    {'label': 'Filme', 'view': 'movie'},
    {'label': 'Serien', 'view': 'tv'},
    {'label': 'Neue Serien', 'view': 'series'},
    {'label': 'Meine Liste', 'view': 'favorites'},
    {'label': 'Live TV', 'view': 'live'},
    {'label': 'Einstellungen', 'view': 'settings'},
  ];

  /// Anzeige-Alias für Backend-Abschnittstitel (nur Darstellung).
  static const _sectionAlias = <String, String>{
    'Fortsetzen': 'Weiterschauen',
    'Beliebt diese Woche': 'Beliebt auf Flixam',
    'Top bewertet': 'Top Filme',
  };

  /// Empfohlene Reihenfolge der Abschnitte (nur Darstellungsreihenfolge).
  static const _sectionOrder = <String>[
    'Beliebt diese Woche',
    'Neu im Kino',
    'Neue Serien',
    'Top bewertet',
    'Kommt bald',
    'Action',
    'Komödie',
    'Drama',
    'Horror',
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

  /// Reihen der Startseite in empfohlener Hierarchie.
  /// Doppelte Titel über Reihen hinweg werden vermieden.
  List<Map<String, dynamic>> _rows() {
    final vm = widget.vm;
    final rows = <Map<String, dynamic>>[];
    final used = <String>{};

    void addRow(String title, List<Map<String, dynamic>> items, String kind) {
      final kept = <Map<String, dynamic>>[];
      for (final item in items) {
        final t = item['title']?.toString() ?? '';
        if (t.isEmpty || used.contains(t)) continue;
        if (!_matchFilter(item)) continue;
        used.add(t);
        kept.add(item);
      }
      if (kept.isEmpty) return;
      rows.add({
        'title': _sectionAlias[title] ?? title,
        'items': kept,
        'kind': kind,
      });
    }

    if (_filter.isEmpty && vm.resume.isNotEmpty) {
      addRow('Fortsetzen', vm.resume, 'resume');
    }
    if (_filter.isEmpty && vm.favorites.isNotEmpty) {
      addRow('Meine Liste', vm.favorites, 'list');
    }

    // Abschnitte in empfohlener Reihenfolge, remainder danach.
    final sections = <Map<String, dynamic>>[];
    for (final raw in ((vm.data?['sections'] as List?) ?? [])) {
      if (raw is! Map) continue;
      sections.add(raw.cast<String, dynamic>());
    }
    int orderOf(Map<String, dynamic> s) {
      final i = _sectionOrder.indexOf(s['title']?.toString() ?? '');
      return i < 0 ? _sectionOrder.length : i;
    }

    sections.sort((a, b) => orderOf(a).compareTo(orderOf(b)));
    for (final section in sections) {
      final title = section['title']?.toString() ?? '';
      final items = ((section['items'] as List?) ?? [])
          .whereType<Map>()
          .map((raw) => raw.cast<String, dynamic>())
          .toList();
      if (title.isEmpty || items.isEmpty) continue;
      addRow(title, items, 'section');
    }
    return rows.take(9).toList();
  }

  void _selectHero(int index) {
    // Hero-Pfeile navigieren in derselben Datenquelle wie das Karussell.
    final items = _fanItems();
    if (items.isEmpty) return;
    final len = items.length;
    _goToFan(((index % len) + len) % len);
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
        backgroundColor: _nfSurface,
        title:
            const Text('Suche', style: TextStyle(color: _nfText, fontSize: 16)),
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
            child: const Text('Abbrechen', style: TextStyle(color: _nfMuted)),
          ),
        ],
      ),
    );
  }

  void _openMobileMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _nfSurface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _navEntries)
              ListTile(
                title: Text(
                  entry['label']!,
                  style: TextStyle(
                    color: _navActive(entry) ? _nfRed : _nfText,
                    fontWeight: _navActive(entry)
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _navTap(entry['view']!);
                },
              ),
          ],
        ),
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
    final carousel = _fanItems();
    if (carousel.isNotEmpty) {
      if (_fan >= carousel.length) _fan = carousel.length - 1;
      if (_fanKey.isEmpty) _fanKey = _itemKey(carousel[_fan]);
      // Das aktuell ausgewaehlte Poster ist die Datenquelle des Hero.
      _selectedHero ??= carousel[_fan];
    }
    final hero = _selectedHero ??
        (heroes.isNotEmpty
            ? heroes.first
            : {
                'title': 'Flixam',
                'overview': 'Startseite wird geladen …',
                'poster_url': '',
                'backdrop_url': '',
              });
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 1100;
    final medium = size.width >= 760;
    // Volle Navigationsleiste erst ab ~1480 px, sonst horizontal scrollbar,
    // damit keine RenderFlex-Überläufe entstehen.
    final navFull = size.width >= 1480;
    final rows = _rows();

    return Container(
      color: _nfBg,
      child: SafeArea(
        child: Stack(
          children: [
            // Scroll-Inhalt: Hero beginnt hinter der Navigation.
            Positioned.fill(
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.depth != 0) return false;
                  final solid = n.metrics.pixels > 30;
                  if (solid != _navSolid) setState(() => _navSolid = solid);
                  return false;
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heroStage(hero, size, wide, medium),
                      // minimalster Abstand, Hero und Karussell nah beieinander (im requested Range 15–20 px),
                      // damit Hero und Karussell gleichzeitig sichtbar sind,
                      // und genug Platz für die unteren Reihen bleibt.
                      SizedBox(height: 5),
                      // Großes überlappendes Karussell in der Mitte.
                      _fanRow(),
                      // platzsparend: Reihe rutscht etwas nach oben.
                      SizedBox(height: 0),
                      for (final row in rows)
                        _PosterRow(
                          key: ValueKey(row['title']),
                          title: row['title'] as String,
                          items:
                              (row['items'] as List).cast<Map<String, dynamic>>(),
                          kind: row['kind'] as String? ?? 'section',
                          vm: vm,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Navigation über dem Hero: transparent, beim Scrollen dunkel.
            Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _topBar(wide, medium, navFull)),
          ],
        ),
      ),
    );
  }

  // ───────────────────────────── Kopfzeile

  Widget _topBar(bool wide, bool medium, bool navFull) {
    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: wide ? 48 : 20),
      decoration: BoxDecoration(
        color: _navSolid ? _nfBg : null,
        gradient: _navSolid
            ? null
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB3000000), Color(0x00000000)],
                stops: [0.0, 1.0],
              ),
        border: _navSolid
            ? const Border(bottom: BorderSide(color: Color(0x22FFFFFF)))
            : null,
      ),
      child: Row(
        children: [
          const Text(
            'FLIXAM',
            style: TextStyle(
              color: _nfRed,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(width: 36),
          if (navFull)
            for (final entry in _navEntries) _navItem(entry)
          else if (medium)
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in _navEntries) _navItem(entry),
                  ],
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Menü',
              onPressed: _openMobileMenu,
              icon: const Icon(Icons.menu, color: _nfText),
            ),
          const Spacer(),
          IconButton(
            tooltip: 'Suche',
            onPressed: _openSearch,
            icon: const Icon(Icons.search, color: _nfText, size: 23),
          ),
          IconButton(
            tooltip: 'Live TV',
            onPressed: () => widget.vm.onNavigate('live'),
            icon: const Icon(Icons.notifications_none, color: _nfText, size: 23),
          ),
          const SizedBox(width: 8),
          TvFocusable(
            onTap: () => widget.vm.onSettings(),
            builder: (focused) => Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _nfRed,
                border: focused ? Border.all(color: Colors.white, width: 2) : null,
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 19),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(Map<String, String> entry) {
    final active = _navActive(entry);
    return Padding(
      padding: const EdgeInsets.only(right: 24),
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
                fontSize: 15,
                fontWeight: active || focused ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: 3,
              width: active || focused ? 26 : 0,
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

  /// Kleine Statuszeile – aus den vorhandenen Daten abgeleitet.
  String _statusLine(Map<String, dynamic> hero, int index) {
    final year = int.tryParse(hero['year']?.toString() ?? '') ?? 0;
    final ratingRaw = hero['rating'];
    final rating = ratingRaw is num ? ratingRaw.toDouble() : 0.0;
    if (year >= DateTime.now().year) return 'NEU';
    if (index == 0) return 'TRENDING';
    if (rating >= 8) return 'TOP-BEWERTET';
    return 'EMPFEHLUNG';
  }

  Widget _heroStage(
      Map<String, dynamic> hero, Size size, bool wide, bool medium) {
    final vm = widget.vm;
    final title = hero['title']?.toString() ?? 'Flixam';
    final backdrop = hero['backdrop_url']?.toString() ?? '';
    // Fallback: das eigene Poster des Titels, nie ein fremdes Bild.
    final heroImage = backdrop.isNotEmpty
        ? backdrop
        : (hero['poster_url']?.toString() ?? '');
    final overview = hero['overview']?.toString() ?? '';
    final src = (vm.heroSources != null && vm.heroSources!.isNotEmpty)
        ? vm.heroSources!.first
        : null;
    final resumeSecs = vm.positionFor(title);
    final listed = vm.isFavorite(hero);
    // Hero-Bühne: auf 55–58 vh reduzieren, damit Hero und Posterreihe
    // gleichzeitig sichtbar sind, ohne dass Cover abgeschnitten werden.
    final heroH = (size.height * 0.54).clamp(300.0, 700.0);

    return SizedBox(
      key: const Key('nf-hero-stage'),
      width: double.infinity,
      height: heroH,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Weiche Überblendung beim Titelwechsel; identische Hoehe, kein Sprung.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: heroImage.isNotEmpty
                ? SizedBox.expand(
                    key: ValueKey(heroImage),
                    child: Image.network(
                      heroImage,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      cacheWidth: 1600,
                      errorBuilder: (_, _, _) => Container(color: _nfBg),
                    ),
                  )
                : SizedBox.expand(
                    key: const ValueKey('hero-no-image'),
                    child: Container(color: _nfBg)),
          ),
          // Verlauf: links dunkel für Text, Mitte natürlich,
          // rechts möglichst viel Originalbild.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xE60B0B0B),
                  Color(0xB30B0B0B),
                  Color(0x590B0B0B),
                  Color(0x000B0B0B),
                ],
                stops: [0.0, 0.32, 0.6, 0.88],
              ),
            ),
          ),
          // Sanfter Übergang nach unten in den Seitenhintergrund.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x000B0B0B), Color(0x000B0B0B), _nfBg],
                stops: [0.6, 0.84, 1.0],
              ),
            ),
          ),
          Positioned(
            left: wide ? 48 : 20,
            // Klar unter der Navigation, auch beim Streifen des Hero.
            top: wide ? 104 : (medium ? 92 : 84),
            right: 24,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: wide ? 720 : (medium ? 640 : 560)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Statuszeile
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _nfRed,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      _statusLine(hero, _hero),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 340),
                    switchInCurve: Curves.easeOut,
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: Column(
                      key: ValueKey('hero-text-$title-$overview'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _nfText,
                            fontSize: wide ? 52 : (medium ? 42 : 32),
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            height: 1.02,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _metaRow(hero),
                        if (overview.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            overview,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFD9D9D9),
                              fontSize: 15,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Primärbutton
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _nfRed,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 30, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6)),
                          elevation: 0,
                        ),
                        onPressed: () =>
                            vm.onHeroPlay(hero, src?['url'], src?['label']),
                        icon: const Icon(Icons.play_arrow, size: 24),
                        label: Text(
                          resumeSecs > 30 ? 'Fortsetzen' : 'Abspielen',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      // Sekundärbutton: dezenter Glas-Look
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0x33FFFFFF),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white30),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6)),
                          elevation: 0,
                        ),
                        onPressed: () => vm.toggleFavorite(hero),
                        icon: Icon(
                          listed ? Icons.check : Icons.add,
                          size: 21,
                        ),
                        label: const Text(
                          'Meine Liste',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                      // Dritter Button: kompakt, sekundär
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: _nfText,
                          backgroundColor: const Color(0x1AFFFFFF),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: () => vm.onOpenDetail(hero),
                        icon: const Icon(Icons.info_outline, size: 19),
                        label: const Text(
                          'Details',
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
            right: wide ? 48 : 20,
            bottom: 48,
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
                  height: 2, child: LinearProgressIndicator(color: _nfRed)),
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
    final runtime = hero['runtime'];
    String runtimeText = '';
    if (runtime is num && runtime > 0) {
      final m = runtime.toInt();
      runtimeText = m >= 60 ? '${m ~/ 60}h ${m % 60}m' : '${m}m';
    }
    final quality = hero['quality']?.toString() ?? '';
    final myRating = vm.ratingFor(hero['title']?.toString() ?? '');
    final mediaType = hero['media_type']?.toString() ?? '';

    final parts = <Widget>[];
    void add(Widget w) {
      if (parts.isNotEmpty) {
        parts.add(const Text('•',
            style: TextStyle(color: _nfGray, fontSize: 13)));
      }
      parts.add(w);
    }

    if (mediaType == 'movie' || mediaType == 'tv') {
      add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: _nfRed.withValues(alpha: 0.16),
          border: Border.all(color: _nfRed.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          mediaType == 'tv' ? 'SERIE' : 'FILM',
          style: const TextStyle(
              color: _nfText, fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
      ));
    }
    if (rating > 0) {
      add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: _nfRed, size: 16),
          const SizedBox(width: 4),
          Text(rating.toStringAsFixed(1),
              style: const TextStyle(
                  color: _nfText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
        ],
      ));
    }
    if (year.isNotEmpty) {
      add(Text(year,
          style: const TextStyle(
              color: _nfText, fontSize: 14, fontWeight: FontWeight.w600)));
    }
    if (genres.isNotEmpty) {
      add(Text(genres.join(', '),
          style: const TextStyle(color: _nfMuted, fontSize: 14)));
    }
    if (runtimeText.isNotEmpty) {
      add(Text(runtimeText,
          style: const TextStyle(color: _nfMuted, fontSize: 14)));
    }
    if (quality.isNotEmpty) {
      add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: _nfGray),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(quality,
            style: const TextStyle(color: _nfMuted, fontSize: 11.5)),
      ));
    }
    if (myRating > 0) {
      add(Text('★ $myRating/5',
          style: const TextStyle(color: _nfRed, fontSize: 14)));
    }

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: parts,
    );
  }

  Widget _heroArrow(IconData icon, VoidCallback onTap, bool primary) {
    return TvFocusable(
      onTap: onTap,
      builder: (focused) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary ? _nfRed : Colors.black.withValues(alpha: 0.6),
          border: Border.all(
              color: focused ? Colors.white : Colors.transparent, width: 2),
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: Icon(icon,
              size: 17, color: primary ? Colors.white : Colors.white70),
        ),
      ),
    );
  }

  // ───────────────────────────── Großes Karussell in der Mitte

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

  /// Datenquelle des Haupt-Karussells: der Hero-Eintrag des Backends plus
  /// die Vereinigung ALLER geladenen /home-Abschnitte. Keine kuenstlichen
  /// Titel, keine 12er-Begrenzung, keine Duplikate (auch nicht ueber
  /// mehrere Datenchargen hinweg).
  List<Map<String, dynamic>> _fanItems() {
    final out = <Map<String, dynamic>>[];
    final seen = <String>{};
    void add(Map<String, dynamic> item) {
      final key = _itemKey(item);
      if (key.isEmpty || seen.contains(key)) return;
      seen.add(key);
      out.add(item);
    }

    final heroTile = widget.vm.data?['hero'];
    if (heroTile is Map) {
      final h = heroTile.cast<String, dynamic>();
      if (_matchFilter(h)) add(h);
    }
    for (final item in _allItems()) {
      add(item);
    }
    return out;
  }

  Widget _fanRow() {
    final items = _fanItems();
    if (items.isEmpty) return const SizedBox.shrink();
    if (_fan >= items.length) _fan = items.length - 1;
    if (_fanFrom > items.length - 1) _fanFrom = _fan.toDouble();
    if (_fanTo > items.length - 1) _fanTo = _fan.toDouble();

    return LayoutBuilder(
      builder: (ctx, con) {
        final width = con.maxWidth;
        // Responsive Postergrößen: einheitliches 2:3-Seitenverhältnis,
        // genug Platz fuer die volle Hoehe und den aktiven Scale-Effekt.
        final cardW = (width * 0.17).clamp(132.0, 232.0);
        final cardH = cardW * 1.5;
        // Grosser Schritt -> nur geringe, dezente Ueberlappung der Nachbarn.
        final step = (cardW * 0.95).clamp(110.0, 220.0);
        final activeScale = 1.16;
        final height = cardH * activeScale + 36;
        final mid = width / 2;
        // Symmetrische Anzahl sichtbarer Nachbarn je nach Fensterbreite.
        final perSide =
            ((mid - cardW * activeScale / 2 - 8) / step).floor().clamp(1, 6);

        return AnimatedBuilder(
          animation: _fanSlide,
          builder: (ctx, _) {
            final pos = _fanPosition;
            final center = pos.round().clamp(0, items.length - 1);
            final visible = <int>{};
            for (var i = center - perSide - 1;
                i <= center + perSide + 1;
                i++) {
              if (i >= 0 && i < items.length) visible.add(i);
            }
            return Focus(
              focusNode: _fanFocus,
              autofocus: true,
              onKeyEvent: _onFanKey,
              child: SizedBox(
                height: height,
                width: width,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    for (final i in visible) ...[
                      () {
                        final d = (i - pos).toDouble();
                        final closeness =
                            (1.0 - d.abs().clamp(0.0, 1.0)).toDouble();
                        final scale = 1.0 + (activeScale - 1.0) * closeness;
                        final left = mid + d * step - (cardW * scale) / 2;
                        final top = (height - cardH * scale) / 2;
                        return Positioned(
                          key: ValueKey('fan-card-$i'),
                          left: left,
                          top: top,
                          child: _fanCard(
                            items[i], i, d, scale, cardW,
                            _fanFocus.hasFocus && i == center),
                        );
                      }(),
                    ],
                    Positioned(
                      right: 8,
                      bottom: 2,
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
              ),
            );
          },
        );
      },
    );
  }

  void _moveFan(int delta) => _goToFan(_fan + delta);

  /// Exakt zentrierte Navigation: `index` wird zur neuen Mitte, von der
  /// aktuellen (ggf. noch animierten) Position aus weich nach rechts/links.
  void _goToFan(int index) {
    final items = _fanItems();
    if (items.isEmpty) return;
    final next = index.clamp(0, items.length - 1);
    final item = items[next];
    _hero = next;
    _fanKey = _itemKey(item);
    if (next != _fan) {
      _fanFrom = _fanPosition;
      _fanTo = next.toDouble();
      _fan = next;
      _fanSlide
        ..reset()
        ..forward();
    }
    // Hero, Quellen und Trailer folgen der neuen Auswahl.
    if (mounted) setState(() => _selectedHero = item);
    widget.vm.onHeroChanged(item);
    _fanFocus.requestFocus();
  }

  /// Zentraler Keyboard-Handler des Karussells (ein Listener, sauber
  /// disposed). Modifikator-Kombinationen bleiben globalen Shortcuts
  /// überlassen; Pfeile scrollen nicht, sondern bewegen die Auswahl.
  KeyEventResult _onFanKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final kb = HardwareKeyboard.instance;
    if (kb.isControlPressed || kb.isMetaPressed || kb.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _moveFan(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _moveFan(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _moveFan(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      node.focusInDirection(TraversalDirection.up);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      node.focusInDirection(TraversalDirection.down);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space) {
      final items = _fanItems();
      if (items.isNotEmpty) widget.vm.onOpenDetail(items[_fan]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      node.unfocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _fanCard(Map<String, dynamic> item, int index, double distance,
      double scale, double cardW, bool focused) {
    final poster = item['poster_url']?.toString() ?? '';
    final active = index == _fan;
    final w = cardW * scale;
    final h = w * 1.5;
    final opacity = (1.0 - distance.abs() * 0.09).clamp(0.65, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateY((distance.clamp(-3, 3) * -0.12).toDouble()),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () {
              // Auswahl setzen UND bestehende Detailfunktion beibehalten.
              _goToFan(index);
              widget.vm.onOpenDetail(item);
            },
            child: Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: _nfSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: active ? _nfRed : Colors.white24,
                  width: active ? 2 : 1,
                ),
                boxShadow: focused
                    ? const [
                        BoxShadow(
                            color: Color(0x99E50914),
                            blurRadius: 18,
                            spreadRadius: 2),
                      ]
                    : (active
                        ? const [
                            BoxShadow(
                                color: Color(0x99000000),
                                blurRadius: 24,
                                offset: Offset(0, 10)),
                          ]
                        : null),
              ),
              // Kein Cropping: das komplette Cover ist im 2:3-Rahmen sichtbar.
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: poster.isNotEmpty
                    ? Image.network(poster,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const _PosterFallbackBox())
                    : const _PosterFallbackBox(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fanArrow(IconData icon, VoidCallback onTap, bool primary) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primary ? _nfRed : Colors.black.withValues(alpha: 0.7),
            border: Border.all(color: Colors.white24, width: 1.5),
          ),
          child: Icon(icon, size: 14,
              color: primary ? Colors.white : Colors.white70),
        ),
      ),
    );
  }

  // ───────────────────────────── Poster-Reihen (klassisch, flach)
}

/// Klassische Streaming-Reihe: einheitliche 2:3-Poster in einer Reihe,
/// Hover-Zoom pro Karte (ohne Verschiebung der Zeile), Pfeile beim Hover,
/// horizontales Scrollen per Mausrad/Trackpad.
class _PosterRow extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String kind;
  final HomeVm vm;

  const _PosterRow({
    super.key,
    required this.title,
    required this.items,
    required this.kind,
    required this.vm,
  });

  @override
  State<_PosterRow> createState() => _PosterRowState();
}

class _PosterRowState extends State<_PosterRow> {
  final ScrollController _scroll = ScrollController();
  bool _hover = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _nudge(double direction) {
    if (!_scroll.hasClients) return;
    final target =
        (_scroll.offset + direction * 480).clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(target,
        duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  Widget _arrow(IconData icon, double dir, bool primary) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: _hover ? 1 : 0.35,
      child: TvFocusable(
        onTap: () => _nudge(dir),
        builder: (focused) => Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _nfElevated,
            border: Border.all(
              color: focused ? _nfRed : Colors.white24,
              width: focused ? 2 : 1,
            ),
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: () => _nudge(dir),
            icon: Icon(icon, size: 16, color: primary ? _nfText : _nfMuted),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardW = width >= 1400
        ? 150.0
        : (width >= 1000 ? 136.0 : (width >= 760 ? 126.0 : 112.0));
    final cardH = cardW * 1.5;

    return Padding(
      padding: const EdgeInsets.only(top: 18, left: 48, right: 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 4, height: 19, color: _nfRed),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _nfText,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _arrow(Icons.arrow_back_ios_new, -1, false),
              const SizedBox(width: 8),
              _arrow(Icons.arrow_forward_ios, 1, true),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: cardH + 18,
            child: MouseRegion(
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                controller: _scroll,
                itemCount: widget.items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (ctx, i) => _PosterCard(
                  item: widget.items[i],
                  kind: widget.kind,
                  vm: widget.vm,
                  width: cardW,
                  height: cardH,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Einzelnes Poster: 2:3, abgerundete Ecken, Hover-Zoom mit Schatten,
/// sichtbarer Fokus-Ring für die Fernbedienung.
class _PosterCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final String kind;
  final HomeVm vm;
  final double width;
  final double height;

  const _PosterCard({
    required this.item,
    required this.kind,
    required this.vm,
    required this.width,
    required this.height,
  });

  @override
  State<_PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<_PosterCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final item = widget.item;
    final title = item['title']?.toString() ?? '';
    final poster = item['poster_url']?.toString() ?? '';
    final year = item['year']?.toString() ?? '';
    final zoomed = _hover;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: TvFocusable(
        onTap: () {
          // In der Weiterschauen-Reihe startet ein Klick direkt an der
          // gespeicherten Stelle, sonst öffnet er die Detailseite.
          if (widget.kind == 'resume') {
            vm.onPlay(item['url']?.toString() ?? '', title, resume: true);
          } else {
            vm.onOpenDetail(item);
          }
        },
        onLongPress: () => vm.onDownload(item),
        builder: (focused) => AnimatedScale(
          scale: zoomed || focused ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: focused ? _nfRed : Colors.transparent,
              width: 2,
            ),
            boxShadow: zoomed || focused
                ? const [
                    BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 18,
                        offset: Offset(0, 8)),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: widget.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                poster.isNotEmpty
                    ? Image.network(
                        poster,
                        fit: BoxFit.cover,
                        cacheWidth: 400,
                        errorBuilder: (_, _, _) =>
                            const _PosterFallbackBox(),
                      )
                    : const _PosterFallbackBox(),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xE6000000)],
                      stops: [0.55, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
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
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (year.isNotEmpty)
                        Text(
                          year,
                          style: const TextStyle(
                              color: _nfMuted, fontSize: 10.5),
                        ),
                    ],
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
}

class _PosterFallbackBox extends StatelessWidget {
  const _PosterFallbackBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _nfSurface,
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: Colors.white24),
    );
  }
}
