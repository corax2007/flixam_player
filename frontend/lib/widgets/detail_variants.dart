import 'dart:ui';
import 'package:flutter/material.dart';
import 'tv_focusable.dart';

/// Gemeinsame Datenbasis für alle Detail-Designs. Enthält ausschließlich
/// bereits vorhandene Daten und Callbacks - keine eigene TMDB-/Speicherlogik.
class DetailVm {
  final String title;
  final String backdrop;
  final String poster;
  final String overview;
  final String tagline;
  final List<dynamic> genres;
  final List<dynamic> cast;
  final List<dynamic> seasons;
  final int runtime;
  final int rating;
  final bool favorite;
  final bool seen;
  final List<Map<String, String>>? sources;
  final bool sourcesLoading;
  final String? trailerKey;
  final Map<String, dynamic> details;
  final Map<String, dynamic> item;

  final void Function(String url, String title) onPlay;
  final void Function(Map<String, dynamic> episode) onPlayEpisode;
  final void Function() onTrailer;
  final void Function() onFavorite;
  final void Function() onSeen;
  final void Function(int rating) onRate;
  final void Function(String note) onNote;
  final void Function() onTagsChanged;
  final void Function(Map<String, dynamic> person) onCastTap;
  final String Function() currentNote;
  final Set<String> Function() currentTags;

  const DetailVm({
    required this.title,
    required this.backdrop,
    required this.poster,
    required this.overview,
    required this.tagline,
    required this.genres,
    required this.cast,
    required this.seasons,
    required this.runtime,
    required this.rating,
    required this.favorite,
    required this.seen,
    required this.sources,
    required this.sourcesLoading,
    required this.trailerKey,
    required this.details,
    required this.item,
    required this.onPlay,
    required this.onPlayEpisode,
    required this.onTrailer,
    required this.onFavorite,
    required this.onSeen,
    required this.onRate,
    required this.onNote,
    required this.onTagsChanged,
    required this.onCastTap,
    required this.currentNote,
    required this.currentTags,
  });
}

const _gold = Color(0xFFD4AF6E);
const _text = Color(0xFFF3EFEA);
const _muted = Color(0xFF9A9287);
const _card = Color(0xFF171512);
const _active = Color(0xFF211E19);

String _fmtDuration(int minutes) {
  if (minutes <= 0) return '–';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return h > 0 ? '$h h $m min' : '$m min';
}

class _Style {
  final bool glass;
  final bool compact;
  final double heroHeight;
  final double posterWidth;
  final double posterHeight;
  final double titleSize;
  final double castPhoto;
  final double radius;
  const _Style({
    required this.glass,
    required this.compact,
    required this.heroHeight,
    required this.posterWidth,
    required this.posterHeight,
    required this.titleSize,
    required this.castPhoto,
    required this.radius,
  });
}

const _cinematic = _Style(
  glass: false,
  compact: false,
  heroHeight: 320,
  posterWidth: 140,
  posterHeight: 210,
  titleSize: 30,
  castPhoto: 96,
  radius: 14,
);
const _minimal = _Style(
  glass: false,
  compact: true,
  heroHeight: 150,
  posterWidth: 78,
  posterHeight: 117,
  titleSize: 21,
  castPhoto: 62,
  radius: 10,
);
const _glass = _Style(
  glass: true,
  compact: false,
  heroHeight: 280,
  posterWidth: 150,
  posterHeight: 225,
  titleSize: 28,
  castPhoto: 110,
  radius: 18,
);

Widget buildDetailVariant(BuildContext context, DetailVm vm, int variant) {
  final style = variant == 2 ? _minimal : (variant == 3 ? _glass : _cinematic);
  return Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    body: _DetailVariantView(vm: vm, style: style),
  );
}

class _DetailVariantView extends StatefulWidget {
  final DetailVm vm;
  final _Style style;
  const _DetailVariantView({required this.vm, required this.style});

  @override
  State<_DetailVariantView> createState() => _DetailVariantViewState();
}

class _DetailVariantViewState extends State<_DetailVariantView> {
  bool _overviewExpanded = false;

  List<Widget> _slivers() {
    final vm = widget.vm;
    final s = widget.style;
    final d = vm.details;
    final meta = <String>[
      if (d['year']?.toString().isNotEmpty ?? false) d['year'].toString(),
      if (vm.runtime > 0) _fmtDuration(vm.runtime),
      if (d['fsk']?.toString().isNotEmpty ?? false) d['fsk'].toString(),
      if (d['rating'] != null) '★ ${d['rating']}',
      if (d['media_type'] == 'tv') 'Serie',
      if (d['status']?.toString().isNotEmpty ?? false) d['status'].toString(),
      ...vm.genres.map((g) => g.toString()),
    ];

    return [
      SliverToBoxAdapter(
        child: SizedBox(
          height: s.heroHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (vm.backdrop.isNotEmpty)
                Image.network(
                  vm.backdrop,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, _, _) => Container(color: _card),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xAA000000),
                      Colors.transparent,
                      Theme.of(context).scaffoldBackgroundColor,
                    ],
                    stops: const [0.0, 0.45, 1.0],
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
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _panel(
              style: s,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(s.radius),
                        child: SizedBox(
                          width: s.posterWidth,
                          height: s.posterHeight,
                          child: vm.poster.isNotEmpty
                              ? Image.network(
                                  vm.poster,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _posterFallback(s),
                                )
                              : _posterFallback(s),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vm.title,
                              maxLines: 3,
                              style: TextStyle(
                                color: _text,
                                fontSize: s.titleSize,
                                fontWeight: FontWeight.w800,
                                height: 1.12,
                              ),
                            ),
                            if (vm.tagline.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                vm.tagline,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final m in meta) _chip(m),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: Colors.black,
                          minimumSize: Size(s.compact ? 130 : 160, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(21),
                          ),
                        ),
                        onPressed: () => vm.onPlay(
                          vm.item['url']?.toString() ?? '',
                          vm.title,
                        ),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Abspielen'),
                      ),
                      if (vm.trailerKey != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _text,
                            side: const BorderSide(color: Color(0x29D4AF6E)),
                            minimumSize: const Size(110, 42),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(21),
                            ),
                          ),
                          onPressed: vm.onTrailer,
                          icon: const Icon(Icons.movie_outlined, size: 18),
                          label: const Text('Trailer'),
                        ),
                      IconButton(
                        tooltip: vm.favorite ? 'Favorit entfernen' : 'Favorit',
                        onPressed: vm.onFavorite,
                        icon: Icon(
                          vm.favorite ? Icons.favorite : Icons.favorite_border,
                          color: vm.favorite ? _gold : _muted,
                        ),
                      ),
                      IconButton(
                        tooltip: vm.seen ? 'Ungesehen' : 'Gesehen',
                        onPressed: vm.onSeen,
                        icon: Icon(
                          vm.seen ? Icons.check_circle : Icons.check_circle_outline,
                          color: vm.seen ? _gold : _muted,
                        ),
                      ),
                    ],
                  ),
                  if (!s.compact && vm.sources != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: [
                        const Text('Quellen:',
                            style: TextStyle(color: _muted, fontSize: 11)),
                        if (vm.sources!.isEmpty)
                          const Text('Keine',
                              style: TextStyle(color: Colors.orange, fontSize: 11))
                        else
                          for (final src in vm.sources!)
                            ActionChip(
                              label: Text(src['label'] ?? '',
                                  style: const TextStyle(fontSize: 10)),
                              onPressed: (src['url']?.isNotEmpty ?? false)
                                  ? () => vm.onPlay(src['url']!, src['label']!)
                                  : null,
                            ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _section('Handlung'),
                _panel(
                  style: s,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSize(
                        duration: const Duration(milliseconds: 180),
                        child: Text(
                          vm.overview.isEmpty ? 'Keine Beschreibung vorhanden.' : vm.overview,
                          maxLines: _overviewExpanded ? null : (s.compact ? 3 : 4),
                          overflow: _overviewExpanded ? null : TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _text,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            setState(() => _overviewExpanded = !_overviewExpanded),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _overviewExpanded ? 'Weniger anzeigen' : 'Mehr anzeigen',
                            style: const TextStyle(
                              color: _gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _section('Besetzung (${vm.cast.length})'),
                if (vm.cast.isEmpty)
                  _panel(
                    style: s,
                    child: const Text('Keine Besetzung vorhanden.',
                        style: TextStyle(color: _muted, fontSize: 12)),
                  )
                else
                  SizedBox(
                    height: s.castPhoto + 50,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: vm.cast.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) =>
                          _castCard(vm.cast[i] as Map<String, dynamic>, s),
                    ),
                  ),
                const SizedBox(height: 18),
                _section('Meine Sammlung'),
                _panel(style: s, child: _personal(s)),
                const SizedBox(height: 18),
                _section('Details'),
                _panel(style: s, child: _details()),
                if (vm.seasons.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _section('Staffeln & Folgen'),
                  for (final season in vm.seasons)
                    _season((season as Map).cast<String, dynamic>()),
                ],
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
    ];
  }

  Widget _details() {
    final d = widget.vm.details;
    final rows = <MapEntry<String, String>>[];
    void add(String label, String value) {
      if (value.trim().isEmpty || value == '–') return;
      rows.add(MapEntry(label, value));
    }

    add('Originaltitel', d['original_title']?.toString() ?? '');
    add('Erscheinungsdatum', d['release_date']?.toString() ?? '');
    add('Laufzeit', _fmtDuration(widget.vm.runtime));
    add('FSK', d['fsk']?.toString() ?? '');
    add('Genres', widget.vm.genres.map((g) => g.toString()).join(', '));
    add('Regie', d['director']?.toString() ?? '');
    add('Drehbuch', d['writer']?.toString() ?? '');
    add('Produktion', (d['production_companies'] as List?)?.join(', ') ?? '');
    add('Länder', (d['production_countries'] as List?)?.join(', ') ?? '');
    add('Sprachen', (d['spoken_languages'] as List?)?.join(', ') ?? '');
    add('Status', d['status']?.toString() ?? '');
    add('TMDB-ID', d['id']?.toString() ?? '');
    add('IMDb', d['imdb_id']?.toString() ?? '');
    if (d['number_of_seasons'] != null) {
      add('Staffeln', d['number_of_seasons'].toString());
    }
    if (d['number_of_episodes'] != null) {
      add('Folgen', d['number_of_episodes'].toString());
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final two = constraints.maxWidth > 800;
        final left = <Widget>[];
        final right = <Widget>[];
        for (var i = 0; i < rows.length; i++) {
          (i.isEven ? left : right).add(_infoRow(rows[i].key, rows[i].value));
        }
        if (two) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: left)),
              const SizedBox(width: 20),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: right)),
            ],
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [...left, ...right]);
      },
    );
  }

  Widget _personal(_Style s) {
    final noteCtrl = TextEditingController(text: widget.vm.currentNote());
    final tags = widget.vm.currentTags();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i von 5 Sternen',
                icon: Icon(
                  i <= widget.vm.rating ? Icons.star : Icons.star_border,
                  color: _gold,
                  size: s.compact ? 26 : 32,
                ),
                onPressed: () => widget.vm.onRate(i),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: noteCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Eigene Notiz, z. B. sehr brutal',
            filled: true,
            fillColor: _card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: Color(0x29D4AF6E)),
            ),
          ),
          onChanged: widget.vm.onNote,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            'Sehr brutal', 'Brutal', 'Gruselig', 'Lustig', 'Empfehlenswert'
          ].map((tag) {
            final active = tags.contains(tag);
            return FilterChip(
              label: Text(tag, style: const TextStyle(fontSize: 10)),
              selected: active,
              selectedColor: _gold.withValues(alpha: 0.22),
              backgroundColor: _card,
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
                widget.vm.onNote(next);
                widget.vm.onTagsChanged();
                setState(() {});
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _season(Map<String, dynamic> season) {
    final no = (season['season'] as num?)?.toInt() ?? 0;
    final episodes = (season['episodes'] as List?) ?? [];
    return _panel(
      style: widget.style,
      child: ExpansionTile(
        initiallyExpanded: no == 1,
        title: Text(
          'Staffel $no – ${season['name']?.toString() ?? ''}',
          style: const TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${episodes.length} Folgen',
            style: const TextStyle(color: _muted, fontSize: 11)),
        children: [
          for (final e in episodes)
            ListTile(
              dense: true,
              title: Text(
                'E${(((e as Map)['episode'] as num?)?.toInt() ?? 0).toString().padLeft(2, '0')} · '
                '${e['title']?.toString() ?? ''}',
                style: const TextStyle(color: _text, fontSize: 12),
              ),
              subtitle: Text(
                e['air_date']?.toString() ?? '',
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.play_circle_fill, color: _gold, size: 24),
                onPressed: () => widget.vm.onPlayEpisode(e.cast<String, dynamic>()),
              ),
            ),
        ],
      ),
    );
  }

  Widget _castCard(Map<String, dynamic> c, _Style s) {
    final img = c['profile_url']?.toString() ?? '';
    return TvFocusable(
      onTap: () => widget.vm.onCastTap(c),
      builder: (focused) => SizedBox(
        width: s.compact ? 88 : 120,
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: focused ? _gold : const Color(0x29D4AF6E),
                  width: focused ? 2 : 1,
                ),
              ),
              child: ClipOval(
                child: SizedBox(
                  width: s.castPhoto,
                  height: s.castPhoto,
                  child: img.isNotEmpty
                      ? Image.network(img,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(color: _active))
                      : Container(
                          color: _active,
                          alignment: Alignment.center,
                          child: const Icon(Icons.person_outline, color: _gold),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              c['name']?.toString() ?? '',
              maxLines: 2,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _text, fontSize: 11, fontWeight: FontWeight.w600, height: 1.2),
            ),
            Text(
              c['character']?.toString() ?? '',
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 9, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(width: 3, height: 16, color: _gold),
          const SizedBox(width: 8),
          Text(text,
              style: const TextStyle(
                  color: _text, fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
      ),
      child: Text(text, style: const TextStyle(color: _gold, fontSize: 11)),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: _text, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _posterFallback(_Style s) => Container(
        color: _active,
        alignment: Alignment.center,
        child: Icon(Icons.movie_outlined, color: _gold, size: s.compact ? 28 : 44),
      );

  Widget _panel({required _Style style, required Widget child}) {
    final content = Padding(
      padding: EdgeInsets.all(style.compact ? 12 : 16),
      child: child,
    );
    if (!style.glass) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.all(Radius.circular(style.radius)),
          border: Border.all(color: const Color(0x29D4AF6E)),
        ),
        child: content,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.all(Radius.circular(style.radius)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _active.withValues(alpha: 0.74),
            borderRadius: BorderRadius.all(Radius.circular(style.radius)),
            border: Border.all(color: _gold.withValues(alpha: 0.3)),
          ),
          child: content,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(slivers: _slivers());
  }
}
