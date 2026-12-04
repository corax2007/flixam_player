import 'dart:math';

import 'package:flutter/material.dart';
import 'home_variants.dart';

/// Card Mode: Oberfläche mit Sammelkarten und 3D-Flip-Effekt.
/// Nutzt dieselbe HomeVm-Datenbasis wie die anderen Designs –
/// keine doppelte API-/Prefs-Logik.
/// Karten werden aus den Hero-Daten und den Sections-Items erzeugt.
class CardModeView extends StatefulWidget {
  final HomeVm vm;
  const CardModeView({super.key, required this.vm});

  @override
  State<CardModeView> createState() => _CardModeViewState();
}

class _CardModeViewState extends State<CardModeView>
    with SingleTickerProviderStateMixin {
  // Animation für 3D-Flip-Position
  late final AnimationController _cardController;
  // Fokus- und Auswahl-State
  int _focusedIndex = 0;
  double _carouselPosition = 0.0;

  // Verzögerung zwischen den Karten-Bewegungen für natürliches Gefühl
  static const _animationDuration = Duration(milliseconds: 280);

  @override
  void initState() {
    super.initState();
    _focusedIndex = 0;
    _carouselPosition = 0.0;
    _cardController = AnimationController(vsync: this, duration: _animationDuration);
    _cardController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _cardController.dispose();
    super.dispose();
  }

  // Alle sichtbaren Karten (Hero + Sections) beschaffen
  List<Map<String, dynamic>> _buildCards() {
    final cards = <Map<String, dynamic>>[];

    // Hero-Hinzufügen (falls vorhanden)
    final heroItem = widget.vm.heroItem;
    if (heroItem is Map) {
      cards.add(heroItem!.cast<String, dynamic>());
    }

    // Sections-Items hinzufügen (maximal 8 Karten)
    final sections = ((widget.vm.data?['sections'] as List?) ?? []);
    int count = 0;
    for (final section in sections) {
      if (count >= 8) break;
      if (section is! Map) continue;
      final items = (section['items'] as List?) ?? [];
      for (final raw in items) {
        if (count >= 8) break;
        if (raw is! Map) continue;
        final item = raw.cast<String, dynamic>();
        // Nur Items mit backdrop/Poster verwenden
        final backdrop = item['backdrop_url']?.toString() ?? '';
        if (backdrop.isEmpty) continue;
        // Doppelungen vermeiden
        if (cards.any((c) => (c['title']?.toString() ?? '').trim().toLowerCase() ==
            (item['title']?.toString() ?? '').trim().toLowerCase())) {
          continue;
        }
        cards.add(item);
        count++;
      }
    }

    return cards;
  }

  // Karte auswählen (Playen)
  void _onCardTap(Map<String, dynamic> selected) {
    final title = selected['title']?.toString() ?? '';
    final url = selected['url']?.toString() ?? '';
    if (url.isNotEmpty) {
      widget.vm.onPlay(url, title);
    } else {
      // Fallback: Detail-Ansicht öffnen
      widget.vm.onOpenDetail(selected);
    }
  }

  // Build-Methode für eine einzelne Karte
  Widget _buildCardWidget(Map<String, dynamic> item, int index) {
    final title = item['title']?.toString() ?? 'Titel';
    final backdrop = item['backdrop_url']?.toString() ?? '';
    final overview = item['overview']?.toString() ?? '';

    return AnimatedBuilder(
      animation: _cardController,
      builder: (_, __) {
        // 3D-Flip: fokussierte Karte frontal, andere leicht gedreht
        final angle = _focusedIndex == index ? 0.0 : 0.3;
        final scale = _focusedIndex == index ? 1.0 : 0.85;

        return Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // Perspective
            ..rotateY(angle)
          ..setEntry(0, 0, scale)
          ..setEntry(1, 1, scale),
          alignment: Alignment.center,
          child: Container(
            width: 260,
            height: 380,
            margin: const EdgeInsets.only(left: 8, right: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.black87,
              boxShadow: [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Hintergrund/Backdrop
                if (backdrop.isNotEmpty)
                  Image.network(
                    backdrop,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => Container(color: Colors.grey[850]),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.grey[900]!, Colors.grey[800]!],
                        stops: [0.3, 1.0],
                      ),
                    ),
                  ),
                // Karte vorne (Poster + Infos)
                Transform(
                  transform: Matrix4.identity()
                    ..rotateY(_focusedIndex == index ? 0.0 : pi), // Flip wenn nicht fokussiert
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: double.infinity,
                    height: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Poster oben-left
                        if (item['poster_url']?.toString().isNotEmpty ?? false)
                          Positioned(
                            left: 12,
                            top: 12,
                            child: Image.network(
                              item['poster_url'],
                              width: 100,
                              height: 150,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  Container(color: Colors.grey[700]),
                            ),
                          ),
                        // Titel unten
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (overview.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  overview,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    height: 1.4,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        // Play-Button unten-right
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: ElevatedButton.icon(
                            onPressed: () => _onCardTap(item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(70, 32),
                            ),
                            icon: const Icon(Icons.play_arrow, size: 16),
                            label: const Text('Abspielen'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Build-Methode für das Raster/Lay-out
  Widget _buildGrid(List<Map<String, dynamic>> cards, BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext ctx, BoxConstraints constraints) {
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              cards.length,
              (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _buildCardWidget(cards[index], index),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = _buildCards();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Card Mode'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Schließen',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Carousel-Hintergrund mit kontinuierlicher Animation
          AnimatedBuilder(
            animation: _cardController,
            builder: (_, __) {
              // Leichte kontinuierliche Verschiebung
              final offset = _carouselPosition * 0.02 * _cardController.value;
              return Transform.translate(
                offset: Offset(offset, 0),
                child: _buildGrid(cards, context),
              );
            },
          ),
          // Fokus-Rail links
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            child: Container(
              width: 48,
              color: Colors.black87,
              child: Center(
                child: Icon(
                  Icons.movie_filter_outlined,
                  color: _focusedIndex >= 0 && _focusedIndex < 8
                      ? Colors.amber
                      : Colors.white70,
                  size: 28,
                ),
              ),
            ),
          ),
          // Steuerungs-Hinweise unten
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pfeiltasten: Karte wechseln | Enter: Abspielen | Escape: Zurück',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, size: 16),
                    label: Text('Schließen'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}