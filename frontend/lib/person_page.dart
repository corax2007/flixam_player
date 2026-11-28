import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'services/theme_service.dart';
import 'widgets/tv_focusable.dart';

/// Alle Filme/Serien eines Schauspielers (TMDB-Person).
class PersonPage extends StatefulWidget {
  final int? personId;
  final String name;
  final ApiService api;
  final void Function(Map<String, dynamic> item) onOpen;

  const PersonPage({
    super.key,
    this.personId,
    required this.name,
    required this.api,
    required this.onOpen,
  });

  @override
  State<PersonPage> createState() => _PersonPageState();
}

class _PersonPageState extends State<PersonPage> {
  Map<String, dynamic>? data;
  bool loading = true;
  bool showFullBio = false;
  String _filter = 'Alle';
  String _sort = 'Neueste zuerst';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filmography(List<dynamic> raw) {
    var items = raw
        .whereType<Map>()
        .map((m) => m.cast<String, dynamic>())
        .where((m) {
          if (_filter == 'Filme' && m['media_type'] != 'movie') return false;
          if (_filter == 'Serien' && m['media_type'] != 'tv') return false;
          final q = _searchCtrl.text.trim().toLowerCase();
          if (q.isEmpty) return true;
          return (m['title']?.toString() ?? '').toLowerCase().contains(q);
        })
        .toList();
    int year(Map<String, dynamic> m) => int.tryParse(m['year']?.toString() ?? '') ?? 0;
    double score(Map<String, dynamic> m) =>
        (m['rating'] as num?)?.toDouble() ?? 0;
    double popularity(Map<String, dynamic> m) =>
        (m['popularity'] as num?)?.toDouble() ?? 0;
    switch (_sort) {
      case 'Älteste zuerst':
        items.sort((a, b) => year(a).compareTo(year(b)));
        break;
      case 'Beliebtheit':
        items.sort((a, b) => popularity(b).compareTo(popularity(a)));
        break;
      case 'Bewertung':
        items.sort((a, b) => score(b).compareTo(score(a)));
        break;
      default:
        items.sort((a, b) => year(b).compareTo(year(a)));
    }
    return items;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.api.person(
        id: widget.personId?.toString(),
        name: widget.name,
      );
      if (!mounted) return;
      setState(() {
        data = result;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = data ?? {};
    final name = d['name']?.toString() ?? widget.name;
    final profile = d['profile_url']?.toString() ?? '';
    final bio = d['biography']?.toString() ?? '';
    final items = _filmography((d['items'] as List?) ?? []);
    final allCount = ((d['items'] as List?) ?? []).length;

    return Scaffold(
      backgroundColor: bg(context),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 280,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (profile.isNotEmpty)
                          Image.network(
                            profile,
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
                SliverToBoxAdapter(
                  child: Transform.translate(
                    offset: const Offset(0, -56),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 3,
                            style: const TextStyle(
                              color: Color(0xFFF3EFEA),
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (d['known_for']?.toString().isNotEmpty ?? false)
                                _chip('Bekannt für: ${d['known_for']}',
                                    accent: true),
                              if (d['birthday']?.toString().isNotEmpty ?? false)
                                _chip('Geb.: ${d['birthday']}'),
                              if (d['place_of_birth']?.toString().isNotEmpty ??
                                  false)
                                _chip(d['place_of_birth'].toString()),
                              if (d['deathday']?.toString().isNotEmpty ?? false)
                                _chip('† ${d['deathday']}'),
                              _chip('${d['item_count'] ?? allCount} Titel'),
                            ],
                          ),
                          if (bio.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            _sectionTitle('Biografie'),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut,
                              child: Text(
                                bio,
                                maxLines: showFullBio ? null : 4,
                                overflow:
                                    showFullBio ? null : TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFF3EFEA),
                                  fontSize: 13,
                                  height: 1.55,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(
                                  () => showFullBio = !showFullBio),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  showFullBio
                                      ? 'Weniger anzeigen'
                                      : 'Mehr anzeigen',
                                  style: const TextStyle(
                                    color: Color(0xFFD4AF6E),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Transform.translate(
                    offset: const Offset(0, -44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Filmografie (${items.length})'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _searchCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Innerhalb der Filmografie suchen',
                              isDense: true,
                              prefixIcon:
                                  Icon(Icons.search, size: 18),
                              filled: true,
                              fillColor: Color(0xFF171512),
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20)),
                                borderSide:
                                    BorderSide(color: Color(0x29D4AF6E)),
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final f in ['Alle', 'Filme', 'Serien'])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(f),
                                      selected: _filter == f,
                                      selectedColor: const Color(0xFFD4AF6E)
                                          .withValues(alpha: 0.22),
                                      backgroundColor:
                                          const Color(0xFF171512),
                                      side: BorderSide(
                                        color: _filter == f
                                            ? const Color(0xFFD4AF6E)
                                            : const Color(0x29D4AF6E),
                                      ),
                                      labelStyle: TextStyle(
                                        color: _filter == f
                                            ? const Color(0xFFD4AF6E)
                                            : const Color(0xFFF3EFEA),
                                        fontSize: 11,
                                      ),
                                      onSelected: (_) =>
                                          setState(() => _filter = f),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Text('Sortierung',
                                  style: TextStyle(
                                      color: Color(0xFF9A9287),
                                      fontSize: 11)),
                              const SizedBox(width: 12),
                              DropdownButton<String>(
                                value: _sort,
                                isDense: true,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Neueste zuerst',
                                      child: Text('Neueste zuerst')),
                                  DropdownMenuItem(
                                      value: 'Älteste zuerst',
                                      child: Text('Älteste zuerst')),
                                  DropdownMenuItem(
                                      value: 'Beliebtheit',
                                      child: Text('Beliebtheit')),
                                  DropdownMenuItem(
                                      value: 'Bewertung',
                                      child: Text('Bewertung')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _sort = v);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (items.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text('Keine Titel gefunden.',
                            style: TextStyle(
                                color: Color(0xFF9A9287), fontSize: 12)),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 30),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 150,
                        childAspectRatio: 2 / 3.2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 14,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _filmCard(items[i]),
                        childCount: items.length,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _filmCard(Map<String, dynamic> item) {
    final poster = item['poster_url']?.toString() ?? '';
    return TvFocusable(
      onTap: () => widget.onOpen(item),
      builder: (focused) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: focused
                    ? const Color(0xFFD4AF6E)
                    : const Color(0x29D4AF6E),
                width: focused ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: poster.isNotEmpty
                  ? Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: const Color(0xFF171512),
                        alignment: Alignment.center,
                        child: const Icon(Icons.movie_outlined,
                            color: Color(0xFFD4AF6E)),
                      ),
                    )
                  : Container(
                      color: const Color(0xFF171512),
                      alignment: Alignment.center,
                      child: const Icon(Icons.movie_outlined,
                          color: Color(0xFFD4AF6E)),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item['title']?.toString() ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFF3EFEA),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            [
              if (item['year'] != null) item['year'].toString(),
              if (item['rating'] != null) '★ ${item['rating']}',
            ].join(' · '),
            style: const TextStyle(
                color: Color(0xFFD4AF6E), fontSize: 10),
          ),
          if (item['character']?.toString().isNotEmpty ?? false)
            Text(
              item['character'].toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Color(0xFF9A9287), fontSize: 9),
            ),
        ],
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

  Widget _chip(String text, {bool accent = false}) {
    return Container(
      margin: const EdgeInsets.only(right: 6, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent
            ? const Color(0xFFD4AF6E).withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent
              ? const Color(0xFFD4AF6E).withValues(alpha: 0.45)
              : const Color(0x29D4AF6E),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: accent
              ? const Color(0xFFD4AF6E)
              : const Color(0xFFF3EFEA),
        ),
      ),
    );
  }
}
