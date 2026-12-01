// Widget-Tests für die Netflix-Home-Variante (homeDesign=4).
// Prüft Layout-Struktur, Scroll-Verhalten der Navigation und die
// Funktions-Anbindung der Buttons an die bestehenden HomeVm-Callbacks.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/widgets/home_variants.dart';
import 'package:frontend/widgets/netflix_home.dart';

HomeVm _vm({
  List<Map<String, dynamic>> resume = const [],
  List<Map<String, dynamic>> favorites = const [],
  Map<String, dynamic>? data,
  void Function(Map<String, dynamic>)? onOpenDetail,
  void Function(Map<String, dynamic>, String?, String?)? onHeroPlay,
  void Function(Map<String, dynamic>)? toggleFavorite,
  void Function()? onSettings,
  void Function(String)? onNavigate,
}) {
  return HomeVm(
    data: data ??
        {
          'hero': {
            'title': 'Testfilm',
            'overview': 'Eine Testbeschreibung.',
            'backdrop_url': 'https://example.org/backdrop.jpg',
            'poster_url': 'https://example.org/poster.jpg',
            'year': '2026',
            'rating': 8.2,
            'genres': ['Action'],
            'runtime': 120,
            'media_type': 'movie',
          },
          'sections': [
            {
              'title': 'Beliebt diese Woche',
              'items': [
                {
                  'title': 'Film A',
                  'poster_url': 'https://example.org/a.jpg',
                  'year': '2023',
                  'media_type': 'movie',
                },
                {
                  'title': 'Film B',
                  'poster_url': 'https://example.org/b.jpg',
                  'year': '2022',
                  'media_type': 'movie',
                },
              ],
            },
            {
              'title': 'Neue Serien',
              'items': [
                {
                  'title': 'Serie A',
                  'poster_url': 'https://example.org/s.jpg',
                  'year': '2024',
                  'media_type': 'tv',
                },
              ],
            },
          ],
        },
    resume: resume,
    favorites: favorites,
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
    onHeroPlay: onHeroPlay ?? (_, __, ___) {},    onHeroChanged: (_) {},
    onTrailer: (_, __) {},
    onSearch: (_) {},
    onSettings: onSettings ?? () {},
    onNavigate: onNavigate ?? (_) {},
    onDownload: (_) {},
    loadDetails: (_) async => {},
    loadSources: (_) async => [],
    isFavorite: (_) => false,
    isSeen: (_) => false,
    ratingFor: (_) => 0,
    noteFor: (_) => '',
    toggleFavorite: toggleFavorite ?? (_) {},
    toggleSeen: (_) {},
    setRating: (_, __) {},
    setNote: (_, __) {},
    onCastTap: (_) {},
    onPlayEpisode: (_, __) {},
  );
}

void main() {
  testWidgets('Netflix-Startseite rendert Hero, Navigation und Reihen',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: NetflixHomeView(vm: _vm())),
    ));
    await tester.pump();

    // Navigation mit allen Einträgen
    expect(find.text('FLIXAM'), findsOneWidget);
    expect(find.text('Startseite'), findsOneWidget);
    expect(find.text('Einstellungen'), findsOneWidget);

    // Hero mit Titel, Statuszeile und Buttons
    expect(find.text('Testfilm'), findsOneWidget);
    expect(find.text('NEU'), findsOneWidget);
    expect(find.text('Abspielen'), findsOneWidget);
    expect(find.text('Meine Liste'),
        findsWidgets); // Nav-Eintrag + Hero-Button
    expect(find.text('Details'), findsOneWidget);

    // Reihen: empfohlene Reihenfolge + Alias
    expect(find.text('Beliebt auf Flixam'), findsOneWidget);
    // Neben der Nav existiert die gleichnamige Reihe als Abschnittstitel.
    expect(
        find.text('Neue Serien'),
        findsNWidgets(2)); // Nav-Eintrag + Reihen-Header
  });

  testWidgets('Navigation wird beim Scrollen dunkel', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: NetflixHomeView(vm: _vm())),
    ));
    await tester.pump();

    final bar = tester.widget<Container>(
      find.ancestor(
        of: find.text('FLIXAM'),
        matching: find.byType(Container),
      ).first,
    );
    // Oben: transparent (kein eigener Hintergrund, nur Verlauf).
    final initial = bar.decoration as BoxDecoration?;
    expect(initial?.color, isNull);

    // Scrollen: Nachhaltig dunkler Hintergrund ab >30 px.
    await tester.drag(find.byType(SingleChildScrollView).first,
        const Offset(0, -200));
    await tester.pumpAndSettle();

    final barAfter = tester.widget<Container>(
      find.ancestor(
        of: find.text('FLIXAM'),
        matching: find.byType(Container),
      ).first,
    );
    final after = barAfter.decoration as BoxDecoration?;
    expect(after?.color, isNotNull);
  });

  testWidgets('Buttons rufen die bestehenden HomeVm-Callbacks auf',
      (tester) async {
    var played = false;
    var detailed = false;
    var favorited = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: NetflixHomeView(
          vm: _vm(
            onHeroPlay: (_, __, ___) => played = true,
            onOpenDetail: (_) => detailed = true,
            toggleFavorite: (_) => favorited = true,
          ),
        ),
      ),
    ));
    await tester.pump();

    await tester.tap(find.text('Abspielen'));
    await tester.pump();
    expect(played, isTrue);

    await tester.tap(find.text('Details'));
    await tester.pump();
    expect(detailed, isTrue);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Meine Liste'));
    await tester.pump();
    expect(favorited, isTrue);
  });

  testWidgets('Poster-Klick öffnet die Detailseite', (tester) async {
    String? opened;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: NetflixHomeView(
          vm: _vm(onOpenDetail: (item) => opened = item['title']?.toString()),
        ),
      ),
    ));
    await tester.pump();

    final poster = find.text('Film A');
    await tester.ensureVisible(poster);
    await tester.pumpAndSettle();
    await tester.tap(poster);
    await tester.pump();
    expect(opened, 'Film A');
  });

  testWidgets('BuildHomeVariant wählt die Netflix-Variante für 4',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: buildHomeVariant(_vm(), 4)),
    ));
    await tester.pump();
    expect(find.byType(NetflixHomeView), findsOneWidget);
  });

  testWidgets('Flache Poster-Reihen ohne Überlappung/Pyramide',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: NetflixHomeView(vm: _vm())),
    ));
    await tester.pump();

    // Das große Karussell in der Mitte darf perspektivisch sein – die
    // normalen Filmreihen darunter jedoch nicht (kein Coverflow/Pyramide).
    final rowFinder = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_PosterRow');
    expect(rowFinder, findsWidgets);
    final transforms = tester.widgetList<Transform>(
        find.descendant(of: rowFinder, matching: find.byType(Transform)));
    for (final t in transforms) {
      final m = t.transform;
      expect(m.entry(3, 2), 0.0,
          reason: 'Keine perspektivischen 3D-Transforms in den Filmreihen');
    }
  });

  // Responsive: Desktop, Laptop, Tablet und kompakte (Mobile/TV-nahe)
  // Größen dürfen keine Layout-Überläufe erzeugen.
  Future<void> pumpAtSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: NetflixHomeView(vm: _vm())),
    ));
    await tester.pump();
  }

  testWidgets('Responsive: Desktop 1600x1000 ohne Überlauf', (tester) async {
    await pumpAtSize(tester, const Size(1600, 1000));
    expect(tester.takeException(), isNull);
    expect(find.text('Startseite'), findsOneWidget);
    expect(find.text('Abspielen'), findsOneWidget);
  });

  testWidgets('Responsive: Laptop 1280x800 ohne Überlauf', (tester) async {
    await pumpAtSize(tester, const Size(1280, 800));
    expect(tester.takeException(), isNull);
    expect(find.text('FLIXAM'), findsOneWidget);
  });

  testWidgets('Responsive: Tablet 834x1112 ohne Überlauf', (tester) async {
    await pumpAtSize(tester, const Size(834, 1112));
    expect(tester.takeException(), isNull);
    expect(find.text('FLIXAM'), findsOneWidget);
    expect(find.text('Abspielen'), findsOneWidget);
  });

  testWidgets('Responsive: Kompakt 480x850 ohne Überlauf', (tester) async {
    await pumpAtSize(tester, const Size(480, 850));
    expect(tester.takeException(), isNull);
    expect(find.text('FLIXAM'), findsOneWidget);
    // Im kompakten Modus erscheint das Menü-Symbol statt der langen Nav.
    expect(find.byTooltip('Menü'), findsOneWidget);
  });
}
