// Widget-Tests fuer das zentrierte Poster-Karussell der Netflix-Startseite.
// Prueft: exakte Mitte (erstes/letztes Poster), Pfeil- und Mausnavigation,
// schnelle Wechsel, vollstaendige Poster und responsive Groessen.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/widgets/netflix_home.dart';
import 'package:frontend/widgets/home_variants.dart';

HomeVm _vm({void Function(Map<String, dynamic>)? onOpenDetail}) {
  final titles = List.generate(8, (i) => 'Film $i');
  return HomeVm(
    data: {
      'hero': {
        'title': 'Hero',
        'poster_url': 'https://example.org/hero.jpg',
        'backdrop_url': 'https://example.org/backdrop.jpg',
      },
      'sections': [
        {
          'title': 'Beliebt diese Woche',
          'items': [
            for (final t in titles)
              {
                'title': t,
                'poster_url': 'https://example.org/${t.replaceAll(' ', '')}.jpg',
                'media_type': 'movie',
                'year': '2024',
              },
          ],
        },
      ],
    },
    resume: const [],
    favorites: const [],
    downloads: 0,
    playlist: 0,
    loading: false,
    heroItem: null,
    heroSources: null,
    heroSourcesLoading: false,
    trailerKey: null,
    activeView: 'home',
    positionFor: (_) => 0,
    onOpenDetail: onOpenDetail ?? (_) {},
    onPlay: (_, __, {resume = false}) {},
    onHeroPlay: (_, __, ___) {},
    onHeroChanged: (_) {},
    onTrailer: (_, __) {},
    onSearch: (_) {},
    onSettings: () {},
    onNavigate: (_) {},
    onDownload: (_) {},
    loadDetails: (_) async => {},
    loadSources: (_) async => [],
    isFavorite: (_) => false,
    isSeen: (_) => false,
    ratingFor: (_) => 0,
    noteFor: (_) => '',
    toggleFavorite: (_) {},
    toggleSeen: (_) {},
    setRating: (_, __) {},
    setNote: (_, __) {},
    onCastTap: (_) {},
    onPlayEpisode: (_, __) {},
  );
}

Future<void> _pumpHome(WidgetTester tester,
    {void Function(Map<String, dynamic>)? onOpenDetail}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: NetflixHomeView(vm: _vm(onOpenDetail: onOpenDetail)),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _card(int index) => find.byKey(ValueKey('fan-card-$index'));

Finder _carousel() => find.byWidgetPredicate((w) =>
    w is Focus && w.focusNode?.debugLabel == 'flixam-fan-carousel');

Size _surface(WidgetTester tester) =>
    tester.view.physicalSize / tester.view.devicePixelRatio;

double _centerOf(WidgetTester tester, int index) {
  final rect = tester.getRect(_card(index));
  return rect.center.dx;
}

void main() {
  testWidgets('Aktives Poster ist exakt in der Mitte (auch das erste)',
      (tester) async {
    await _pumpHome(tester);
    final width = _surface(tester).width;
    expect(_carousel(), findsOneWidget);
    expect(_card(0), findsOneWidget);
    expect((_centerOf(tester, 0) - width / 2).abs(), lessThan(1.0),
        reason: 'erstes Poster muss horizontal exakt zentriert sein');
  });

  testWidgets('Pfeiltasten bewegen und zentrieren jedes Poster', (tester) async {
    await _pumpHome(tester);
    final mid = _surface(tester).width / 2;
    for (var i = 1; i < 8; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_card(i), findsOneWidget, reason: 'Poster $i fehlt');
      expect((_centerOf(tester, i) - mid).abs(), lessThan(1.0),
          reason: 'Poster $i nach Rechts-Navigation nicht mittig');
    }
    // Letztes Poster ist mittig, obwohl rechts keine Nachbarn mehr existieren.
    expect((_centerOf(tester, 7) - mid).abs(), lessThan(1.0));

    for (var i = 6; i >= 0; i--) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect((_centerOf(tester, i) - mid).abs(), lessThan(1.0),
          reason: 'Poster $i nach Links-Navigation nicht mittig');
    }
    expect((_centerOf(tester, 0) - mid).abs(), lessThan(1.0));
  });

  testWidgets('Schnelle mehrfache Pfeiltasten lassen die Mitte stabil',
      (tester) async {
    await _pumpHome(tester);
    final mid = _surface(tester).width / 2;
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    }
    await tester.pumpAndSettle();
    expect((_centerOf(tester, 6) - mid).abs(), lessThan(1.0));
    for (var i = 0; i < 9; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    }
    await tester.pumpAndSettle();
    expect((_centerOf(tester, 0) - mid).abs(), lessThan(1.0),
        reason: 'Clamp am ersten Poster darf die Mitte nicht verschieben');
  });

  testWidgets('Mausklick auf Nachbar macht ihn zum aktiven Poster',
      (tester) async {
    await _pumpHome(tester);
    final mid = _surface(tester).width / 2;
    await tester.tap(_card(2));
    await tester.pumpAndSettle();
    expect((_centerOf(tester, 2) - mid).abs(), lessThan(1.0));
    // Das nun aktive Poster oeffnet per Klick die Detailseite.
    String? opened;
    await _pumpHome(tester, onOpenDetail: (i) => opened = i['title']);
    await tester.tap(_card(2));
    await tester.pumpAndSettle();
    expect(opened, 'Film 2');
  });

  testWidgets('ENTER oeffnet Details, ESC verlaesst den Fokus', (tester) async {
    String? opened;
    await _pumpHome(tester, onOpenDetail: (i) => opened = i['title']);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(opened, 'Film 0');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel,
        isNot('flixam-fan-carousel'));
  });

  testWidgets('Poster vollstaendig und gross genug (kein Cropping)',
      (tester) async {
    await _pumpHome(tester);
    final rect = tester.getRect(_card(0));
    expect(rect.width, greaterThan(150));
    expect(rect.height, greaterThan(220));
    expect((rect.width / rect.height - 2 / 3).abs(), lessThan(0.02),
        reason: 'einheitliches 2:3-Seitenverhaeltnis');
    // Kein ClipRect im Karussell -> keine abgeschnittenen Cover.
    expect(find.descendant(of: _carousel(), matching: find.byType(ClipRect)),
        findsNothing);
    expect(find.descendant(
        of: _carousel(),
        matching: find.byWidgetPredicate(
            (w) => w is Image && w.fit == BoxFit.contain)), findsWidgets);
  });

  testWidgets('Pfeile oben/unten wechseln Fokus ohne die Auswahl zu verschieben',
      (tester) async {
    await _pumpHome(tester);
    final mid = _surface(tester).width / 2;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect((_centerOf(tester, 0) - mid).abs(), lessThan(1.0));
  });

  testWidgets('Nur ein Fokus im Karussell (keine Doppel-Fokussierung)',
      (tester) async {
    await _pumpHome(tester);
    // Keine verschachtelten Fokus-Knoten in den Postern: genau ein Fokus
    // (der Karussell-Knoten selbst), nie mehrere gleichzeitig aktive Kacheln.
    expect(find.descendant(of: _carousel(), matching: find.byType(Focus)),
        findsNothing);
  });

  testWidgets('Zentrierung bei verschiedenen Fenstergroessen', (tester) async {
    await _pumpHome(tester);
    for (final size in [
      const Size(1600, 1000),
      const Size(1280, 800),
      const Size(834, 1112),
      const Size(480, 850),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      final mid = size.width / 2;
      expect(_card(0), findsOneWidget, reason: 'Poster fehlt bei $size');
      expect((_centerOf(tester, 0) - mid).abs(), lessThan(1.0),
          reason: 'Poster nicht mittig bei $size');
      expect(tester.takeException(), isNull, reason: 'Overflow bei $size');
    }
    await tester.binding.setSurfaceSize(null);
  });
}
