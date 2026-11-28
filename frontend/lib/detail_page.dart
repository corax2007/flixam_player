import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/api_service.dart';
import 'services/user_prefs.dart';
import 'services/availability_service.dart';
import 'person_page.dart';
import 'services/theme_service.dart';
import 'widgets/tv_focusable.dart';

/// Vollbild-Details zu einem Film/einer Serie (TMDB).
class DetailPage extends StatefulWidget {
  final Map<String, dynamic> item;
  final ApiService api;
  final void Function(String url, String title, {bool resume}) onPlay;
  final void Function(List<Map<String, dynamic>> episodes)? onPlayFromHere;
  final VoidCallback? onChanged;
  final bool autoPlaySeason;

  const DetailPage({
    super.key,
    required this.item,
    required this.api,
    required this.onPlay,
    this.onPlayFromHere,
    this.onChanged,
    this.autoPlaySeason = false,
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  Map<String, dynamic>? details;
  final UserPrefs prefs = UserPrefs();
  bool loading = true;
  List<Map<String, String>>? availableSources;
  int myRating = 0;
  late final TextEditingController noteCtrl;
  final Set<int> _openSeasons = {1};
  int _detailTab = 0;
  bool _overviewExpanded = false;

  @override
  void initState() {
    super.initState();
    final itemTitle = widget.item['title']?.toString() ?? '';
    myRating = prefs.ratingFor(itemTitle);
    noteCtrl = TextEditingController(text: prefs.noteFor(itemTitle));
    _load();
    _loadSources();
  }

  @override
  void dispose() {
    noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSources() async {
    try {
      final sources = await AvailabilityService.instance.providerOptions(
        widget.item['title']?.toString() ?? '',
      );
      if (!mounted) return;
      setState(() => availableSources = sources);
    } catch (_) {
      if (mounted) setState(() => availableSources = []);
    }
  }

  Future<void> _load() async {
    try {
      final data = await widget.api.details(
        title: widget.item['title']?.toString() ?? '',
        year: widget.item['year']?.toString(),
        type: widget.item['media_type']?.toString(),
      );
      if (!mounted) return;
      setState(() {
        details = data;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  String _fmtDuration(int minutes) {
    if (minutes <= 0) return '–';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '$h h $m min' : '$m min';
  }

  String _fmtMoney(dynamic value) {
    final v = (value is num) ? value.toInt() : 0;
    if (v <= 0) return '–';
    if (v >= 1000000) return '\$${(v / 1000000).toStringAsFixed(1)} Mio.';
    return '\$$v';
  }

  Widget _info(String label, String value) {
    if (value.trim().isEmpty || value == '–') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 132, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.white54))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, color: Colors.white))),
        ],
      ),
    );
  }

  Widget _chip(String text, {bool accentChip = false}) {
    return Container(
      margin: const EdgeInsets.only(right: 6, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: accentChip
            ? const Color(0xFFD4AF6E).withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentChip
              ? const Color(0xFFD4AF6E).withValues(alpha: 0.45)
              : const Color(0x29D4AF6E),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: accentChip ? const Color(0xFFD4AF6E) : const Color(0xFFF3EFEA),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(width: 3, height: 16, color: const Color(0xFFD4AF6E)),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFFF3EFEA),
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumeInfo(String title) {
    final pos = prefs.positionFor(title);
    final dur = prefs.durationFor(title);
    if (pos <= 30 || dur <= pos + 10) return const SizedBox.shrink();
    final rest = dur - pos;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: (pos / dur).clamp(0.0, 1.0), minHeight: 3),
          Text(
            'Fortsetzen · noch ${rest ~/ 60} Min.',
            style: const TextStyle(fontSize: 9, color: Colors.lightGreenAccent),
          ),
        ],
      ),
    );
  }

  /// Alle Folgen ab der gegebenen Episode (optional nur innerhalb derselben
  /// Staffel) - fuer "Ab hier wiedergeben" und den Dauerbetrieb.
  List<Map<String, dynamic>> _followingEpisodes(
    Map<String, dynamic> ep, {
    bool sameSeasonOnly = false,
  }) {
    final following = <Map<String, dynamic>>[];
    bool started = false;
    for (final s in ((details?['seasons'] as List?) ?? [])) {
      final season = s as Map;
      if (sameSeasonOnly && started && season['season'] != ep['season']) break;
      for (final e in ((season['episodes'] as List?) ?? [])) {
        final m = (e as Map).cast<String, dynamic>();
        if (!started &&
            m['season'] == ep['season'] &&
            m['episode'] == ep['episode']) {
          started = true;
        }
        if (started) following.add(m);
      }
    }
    return following;
  }

  List<Map<String, dynamic>> _episodesWithShow(
    List<Map<String, dynamic>> episodes,
  ) {
    final show = widget.item['title']?.toString() ?? '';
    return episodes.map((e) {
      final m = Map<String, dynamic>.from(e);
      m['showTitle'] = show;
      return m;
    }).toList();
  }

  Widget _episodeTile(Map<String, dynamic> ep) {
    final still = ep['still_url']?.toString() ?? '';
    final no = (ep['episode'] as num?)?.toInt() ?? 0;
    final parts = <String>[
      if (ep['air_date']?.toString().isNotEmpty ?? false) ep['air_date'].toString(),
      if (((ep['runtime'] as num?)?.toInt() ?? 0) > 0) '${ep['runtime']} min',
      if (ep['rating'] != null) '★ ${ep['rating']}',
    ];
    Future<void> openMenu(Offset pos) async {
      final choice = await showMenu<String>(
          context: context,
          color: surf(context),
          position: RelativeRect.fromLTRB(
            pos.dx,
            pos.dy,
            pos.dx,
            pos.dy,
          ),
          items: const [
            PopupMenuItem(value: 'fromHere', child: Text('Ab hier wiedergeben')),
          ],
        );
        if (choice != 'fromHere') return;
      widget.onPlayFromHere?.call(
          _episodesWithShow(_followingEpisodes(ep)),
        );
    }
    return GestureDetector(
      onLongPress: () => openMenu(const Offset(320, 320)),
      onSecondaryTapDown: (d) => openMenu(d.globalPosition),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 64,
            height: 40,
            child: still.isNotEmpty
                ? Image.network(still, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(color: Colors.grey.shade800))
                : Container(color: Colors.grey.shade800),
          ),
        ),
        title: Text(
          'E${no.toString().padLeft(2, '0')} · ${ep['title']?.toString() ?? ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(parts.join(' · '),
                style: const TextStyle(fontSize: 10, color: Colors.white54)),
            _resumeInfo(ep['title']?.toString() ?? ''),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.play_circle_fill, color: accent(context), size: 28),
          tooltip: 'Folge abspielen',
          onPressed: () {
            final epTitle = ep['title']?.toString() ?? 'Folge';
            if (widget.onPlayFromHere != null) {
              final queue = _followingEpisodes(ep, sameSeasonOnly: true);
              if (queue.isNotEmpty) {
                widget.onPlayFromHere?.call(_episodesWithShow(queue));
                return;
              }
            }
            widget.onPlay(
              ep['url']?.toString() ?? '',
              epTitle,
              resume: prefs.positionFor(epTitle) > 30,
            );
          },
        ),
      ),
    );
  }

  Widget _seasonTile(Map<String, dynamic> season) {
    final number = (season['season'] as num?)?.toInt() ?? 0;
    final episodes = (season['episodes'] as List?) ?? [];
    final poster = season['poster_url']?.toString() ?? '';
    return Card(
      color: surf(context),
      child: ExpansionTile(
        initiallyExpanded: _openSeasons.contains(number),
        onExpansionChanged: (open) => setState(() {
          if (open) {
            _openSeasons.add(number);
          } else {
            _openSeasons.remove(number);
          }
        }),
        leading: poster.isNotEmpty
            ? ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 38,
                  height: 52,
                  child: Image.network(poster, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: Colors.grey.shade800)),
                ),
              )
            : const Icon(Icons.tv, color: Colors.white70),
        title: Text('Staffel $number – ${season['name']?.toString() ?? ''}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text('${episodes.length} Folgen',
            style: const TextStyle(fontSize: 11, color: Colors.white54)),
        children: [
          for (final ep in episodes)
            _episodeTile((ep as Map).cast<String, dynamic>()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = details ?? {};
    final title = d['title']?.toString() ??
        widget.item['title']?.toString() ?? 'Details';
    final backdrop = d['backdrop_url']?.toString() ??
        widget.item['backdrop_url']?.toString() ?? '';
    final poster = d['poster_url']?.toString() ??
        widget.item['poster_url']?.toString() ?? '';
    final overview = d['overview']?.toString() ??
        widget.item['overview']?.toString() ?? '';
    final genres = (d['genres'] as List?) ?? [];
    final cast = (d['cast'] as List?) ?? [];
    final seasons = (d['seasons'] as List?) ?? [];
    final runtime = (d['runtime'] as num?)?.toInt() ?? 0;
    final tabs = ['Übersicht', 'Besetzung', 'Details', 'Meine Sammlung'];

    return CallbackShortcuts(
      bindings: {
        SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Scaffold(
        backgroundColor: bg(context),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  // --- Cinematic Hero -------------------------------------
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 300,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (backdrop.isNotEmpty)
                            Image.network(
                              backdrop,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, _, _) =>
                                  Container(color: surf(context)),
                            ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x99000000),
                                  Colors.transparent,
                                  Color(0xFF0E0D0B),
                                ],
                                stops: [0.0, 0.4, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            top: 12,
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                tooltip: 'Zurück',
                                icon: const Icon(Icons.arrow_back,
                                    color: Colors.white),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // --- Titel, Poster, Meta, Aktionen ----------------------
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -70),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: 128,
                                height: 192,
                                child: poster.isNotEmpty
                                    ? Image.network(
                                        poster,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          color: const Color(0xFF171512),
                                        ),
                                      )
                                    : Container(
                                        color: const Color(0xFF171512),
                                        alignment: Alignment.center,
                                        child: const Icon(Icons.movie_outlined,
                                            color: Color(0xFFD4AF6E), size: 40),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 3,
                                    style: const TextStyle(
                                      color: Color(0xFFF3EFEA),
                                      fontSize: 27,
                                      fontWeight: FontWeight.w800,
                                      height: 1.12,
                                    ),
                                  ),
                                  if (d['tagline']?.toString().isNotEmpty ??
                                      false) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      d['tagline'].toString(),
                                      style: const TextStyle(
                                        color: Color(0xFF9A9287),
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  Wrap(
                                    children: [
                                      if (d['year']?.toString().isNotEmpty ??
                                          false)
                                        _chip(d['year'].toString(),
                                            accentChip: true),
                                      if (runtime > 0)
                                        _chip(_fmtDuration(runtime)),
                                      if (d['fsk']?.toString().isNotEmpty ??
                                          false)
                                        _chip(d['fsk'].toString()),
                                      if (d['rating'] != null)
                                        _chip('★ ${d['rating']}'),
                                      if (d['media_type'] == 'tv')
                                        _chip('Serie'),
                                      if (d['status']?.toString().isNotEmpty ??
                                          false)
                                        _chip(d['status'].toString()),
                                    ],
                                  ),
                                  if (genres.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Wrap(
                                      children: [
                                        for (final g in genres)
                                          _chip(g.toString()),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -58),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD4AF6E),
                                foregroundColor: Colors.black,
                                minimumSize: const Size(160, 42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(21),
                                ),
                              ),
                              onPressed: () => widget.onPlay(
                                widget.item['url']?.toString() ?? '',
                                title,
                              ),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Jetzt abspielen'),
                            ),
                            if (d['trailer']?.toString().isNotEmpty ?? false)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFF3EFEA),
                                  side: const BorderSide(
                                      color: Color(0x29D4AF6E)),
                                  minimumSize: const Size(120, 42),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(21),
                                  ),
                                ),
                                onPressed: () async {
                                  await Clipboard.setData(ClipboardData(
                                    text:
                                        'https://www.youtube.com/watch?v=${d['trailer']}',
                                  ));
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Trailer-Link kopiert')),
                                  );
                                },
                                icon: const Icon(Icons.movie_outlined,
                                    size: 18),
                                label: const Text('Trailer'),
                              ),
                            IconButton(
                              tooltip: prefs.isFavorite(widget.item)
                                  ? 'Aus Favoriten entfernen'
                                  : 'Zu Favoriten',
                              onPressed: () async {
                                await prefs.toggleFavorite(widget.item);
                                widget.onChanged?.call();
                                if (mounted) setState(() {});
                              },
                              icon: Icon(
                                prefs.isFavorite(widget.item)
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: prefs.isFavorite(widget.item)
                                    ? const Color(0xFFD4AF6E)
                                    : const Color(0xFF9A9287),
                              ),
                            ),
                            IconButton(
                              tooltip: prefs.isSeen(widget.item)
                                  ? 'Als ungesehen markieren'
                                  : 'Als gesehen markieren',
                              onPressed: () async {
                                await prefs.toggleSeen(widget.item);
                                if (mounted) setState(() {});
                              },
                              icon: Icon(
                                prefs.isSeen(widget.item)
                                    ? Icons.check_circle
                                    : Icons.check_circle_outline,
                                color: prefs.isSeen(widget.item)
                                    ? const Color(0xFFD4AF6E)
                                    : const Color(0xFF9A9287),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // --- Tabs -----------------------------------------------
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var i = 0; i < tabs.length; i++)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(tabs[i]),
                                    selected: _detailTab == i,
                                    selectedColor: const Color(0xFFD4AF6E)
                                        .withValues(alpha: 0.22),
                                    backgroundColor: const Color(0xFF171512),
                                    side: BorderSide(
                                      color: _detailTab == i
                                          ? const Color(0xFFD4AF6E)
                                          : const Color(0x29D4AF6E),
                                    ),
                                    labelStyle: TextStyle(
                                      color: _detailTab == i
                                          ? const Color(0xFFD4AF6E)
                                          : const Color(0xFFF3EFEA),
                                      fontSize: 12,
                                    ),
                                    onSelected: (_) =>
                                        setState(() => _detailTab = i),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // --- Tab-Inhalt -----------------------------------------
                  if (_detailTab == 0) ..._overviewSlivers(d, overview, genres, cast, seasons),
                  if (_detailTab == 1) ..._castSlivers(cast, d),
                  if (_detailTab == 2) ..._detailsSlivers(d, runtime, genres),
                  if (_detailTab == 3) ..._collectionSlivers(title),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              ),
      ),
    );
  }

  List<Widget> _overviewSlivers(
    Map<String, dynamic> d,
    String overview,
    List<dynamic> genres,
    List<dynamic> cast,
    List<dynamic> seasons,
  ) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (availableSources == null)
                const SizedBox(width: 140, child: LinearProgressIndicator())
              else
                Wrap(
                  spacing: 8,
                  children: [
                    const Text('Verfügbar bei:',
                        style: TextStyle(
                            color: Color(0xFF9A9287), fontSize: 12)),
                    if (availableSources!.isEmpty)
                      const Text('Kein Anbieter',
                          style: TextStyle(color: Colors.orange, fontSize: 12))
                    else
                      for (final source in availableSources!)
                        ActionChip(
                          label: Text(source['label'] ?? '',
                              style: const TextStyle(fontSize: 10)),
                          onPressed: (source['url']?.isNotEmpty ?? false)
                              ? () => widget.onPlay(source['url']!,
                                  source['label']!)
                              : null,
                        ),
                  ],
                ),
              if (overview.isNotEmpty) ...[
                const SizedBox(height: 20),
                _sectionTitle('Handlung'),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: Text(
                    overview,
                    maxLines: _overviewExpanded ? null : 4,
                    overflow: _overviewExpanded ? null : TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFF3EFEA),
                      fontSize: 13,
                      height: 1.55,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () =>
                      setState(() => _overviewExpanded = !_overviewExpanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _overviewExpanded ? 'Weniger anzeigen' : 'Mehr anzeigen',
                      style: const TextStyle(
                          color: Color(0xFFD4AF6E),
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
              if (cast.isNotEmpty) ...[
                const SizedBox(height: 8),
                _sectionTitle('Top-Besetzung'),
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: cast.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (ctx, i) =>
                        _castCard(cast[i] as Map<String, dynamic>, compact: true),
                  ),
                ),
              ],
              if (seasons.isNotEmpty) ...[
                const SizedBox(height: 20),
                _sectionTitle('Staffeln & Folgen'),
                for (final season in seasons)
                  _seasonTile((season as Map).cast<String, dynamic>()),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  Widget _castCard(Map<String, dynamic> c, {bool compact = false}) {
    final img = c['profile_url']?.toString() ?? '';
    final rawId = c['id'];
    final photoSize = compact ? 82.0 : 116.0;
    return TvFocusable(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PersonPage(
              personId: rawId is int
                  ? rawId
                  : int.tryParse(rawId?.toString() ?? ''),
              name: c['name']?.toString() ?? '',
              api: widget.api,
              onOpen: (item) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DetailPage(
                      item: item,
                      api: widget.api,
                      onPlay: widget.onPlay,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      builder: (focused) => SizedBox(
        width: compact ? 100 : 140,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: focused
                      ? const Color(0xFFD4AF6E)
                      : const Color(0x29D4AF6E),
                  width: focused ? 2 : 1,
                ),
              ),
              child: ClipOval(
                child: SizedBox(
                  width: photoSize,
                  height: photoSize,
                  child: img.isNotEmpty
                      ? Image.network(img, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: const Color(0xFF211E19)))
                      : Container(
                          color: const Color(0xFF211E19),
                          alignment: Alignment.center,
                          child: const Icon(Icons.person_outline,
                              color: Color(0xFFD4AF6E)),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              c['name']?.toString() ?? '',
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: const Color(0xFFF3EFEA),
                  fontSize: compact ? 11 : 13,
                  fontWeight: FontWeight.w600,
                  height: 1.2),
            ),
            const SizedBox(height: 2),
            Text(
              c['character']?.toString() ?? '',
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Color(0xFF9A9287), fontSize: 10, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _castSlivers(List<dynamic> cast, Map<String, dynamic> d) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Besetzung (${cast.length})'),
              if (cast.isEmpty)
                const Text('Keine Besetzung vorhanden.',
                    style: TextStyle(color: Color(0xFF9A9287), fontSize: 12))
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 700 ? 5 : 3;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 18,
                      children: [
                        for (final c in cast)
                          SizedBox(
                            width: (constraints.maxWidth - 28) / crossAxisCount,
                            child: _castCard(c as Map<String, dynamic>),
                          ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: 20),
              _sectionTitle('Crew'),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  if (d['director']?.toString().isNotEmpty ?? false)
                    _chip('Regie: ${d['director']}'),
                  if (d['writer']?.toString().isNotEmpty ?? false)
                    _chip('Drehbuch: ${d['writer']}'),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _detailsSlivers(
    Map<String, dynamic> d,
    int runtime,
    List<dynamic> genres,
  ) {
    final rows = <MapEntry<String, String>>[];
    void add(String label, String value) {
      if (value.trim().isEmpty || value == '–') return;
      rows.add(MapEntry(label, value));
    }

    add('Originaltitel', d['original_title']?.toString() ?? '');
    add('Erscheinungsdatum', d['release_date']?.toString() ?? '');
    add('Laufzeit', _fmtDuration(runtime));
    add('FSK', d['fsk']?.toString() ?? '');
    add('Genres', genres.map((g) => g.toString()).join(', '));
    add('Regie', d['director']?.toString() ?? '');
    add('Drehbuch', d['writer']?.toString() ?? '');
    add('Produktion', (d['production_companies'] as List?)?.join(', ') ?? '');
    add('Länder', (d['production_countries'] as List?)?.join(', ') ?? '');
    add('Sprachen', (d['spoken_languages'] as List?)?.join(', ') ?? '');
    add('Status', d['status']?.toString() ?? '');
    add('Budget', _fmtMoney(d['budget']));
    add('Einnahmen', _fmtMoney(d['revenue']));
    add('Beliebtheit', d['popularity']?.toString() ?? '');
    add('TMDB-ID', d['id']?.toString() ?? '');
    add('IMDb', d['imdb_id']?.toString() ?? '');
    if (d['number_of_seasons'] != null) {
      add('Staffeln', d['number_of_seasons'].toString());
    }
    if (d['number_of_episodes'] != null) {
      add('Folgen', d['number_of_episodes'].toString());
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Details'),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoColumns = constraints.maxWidth > 900;
                  if (twoColumns) {
                    final left = <MapEntry<String, String>>[];
                    final right = <MapEntry<String, String>>[];
                    for (var i = 0; i < rows.length; i++) {
                      (i.isEven ? left : right).add(rows[i]);
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [for (final r in left) _info(r.key, r.value)],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [for (final r in right) _info(r.key, r.value)],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final r in rows) _info(r.key, r.value)],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _collectionSlivers(String title) {
    final pos = prefs.positionFor(title);
    final dur = prefs.durationFor(title);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Meine Sammlung'),
              if (pos > 30 && dur > pos + 10) ...[
                LinearProgressIndicator(
                  value: (pos / dur).clamp(0.0, 1.0),
                  color: const Color(0xFFD4AF6E),
                  backgroundColor: Colors.white12,
                ),
                const SizedBox(height: 6),
                Text(
                  'Fortsetzen ${_fmtClock(Duration(seconds: pos))} · noch '
                  '${_fmtClock(Duration(seconds: dur - pos))}',
                  style: const TextStyle(
                      color: Color(0xFFD4AF6E), fontSize: 11),
                ),
                const SizedBox(height: 16),
              ],
              const Text('Meine Bewertung',
                  style: TextStyle(
                      color: Color(0xFFF3EFEA),
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i von 5 Sternen',
                      icon: Icon(
                        i <= myRating ? Icons.star : Icons.star_border,
                        color: const Color(0xFFD4AF6E),
                        size: 34,
                      ),
                      onPressed: () async {
                        setState(() => myRating = i);
                        await prefs.setRating(title, i);
                        widget.onChanged?.call();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Notiz',
                  style: TextStyle(
                      color: Color(0xFFF3EFEA),
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Eigene Notiz, z. B. sehr brutal',
                  filled: true,
                  fillColor: Color(0xFF171512),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                    borderSide: BorderSide(color: Color(0x29D4AF6E)),
                  ),
                ),
                onChanged: (v) => prefs.setNote(title, v),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  'Sehr brutal', 'Brutal', 'Gruselig', 'Lustig', 'Empfehlenswert'
                ].map((tag) {
                  final active = noteCtrl.text.split(',').map((t) => t.trim()).contains(tag);
                  return FilterChip(
                    label: Text(tag,
                        style: const TextStyle(fontSize: 11)),
                    selected: active,
                    selectedColor: const Color(0xFFD4AF6E)
                        .withValues(alpha: 0.22),
                    backgroundColor: const Color(0xFF171512),
                    side: const BorderSide(color: Color(0x29D4AF6E)),
                    onSelected: (_) {
                      final current = noteCtrl.text
                          .split(',')
                          .map((t) => t.trim())
                          .where((t) => t.isNotEmpty)
                          .toList();
                      if (current.contains(tag)) {
                        current.remove(tag);
                      } else {
                        current.add(tag);
                      }
                      final next = current.join(', ');
                      noteCtrl.text = next;
                      prefs.setNote(title, next);
                      widget.onChanged?.call();
                      setState(() {});
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  String _fmtClock(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0
        ? '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
        : '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
