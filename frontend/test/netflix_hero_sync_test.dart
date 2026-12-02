// Tests fuer die dynamische Verbindung zwischen Poster-Karussell und Hero.
// Prueft Hero-Daten/Buttons, alle Eintraege, Serien, Nachladen und Fehlerfaelle.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/home_variants.dart';
import 'package:frontend/widgets/netflix_home.dart';

List<Map<String, dynamic>> _items() {
  final list = List.generate(14, (i) {
    return <String, dynamic>{
      'title': 'Titel $i',
      'poster_url': 'https://example.org/p$i.jpg',
      'backdrop_url': 'https://example.org/b$i.jpg',
      'overview': 'Beschreibung $i',
      'year': '${2020 + i}',
      'rating': 5.0 + i / 10,
      'genres': i.isEven ? ['Action', 'Drama'] : ['Komödie'],
      'media_type': i == 12 ? 'tv' : 'movie',
      'url': 'plugin://flixam/search/Titel%20$i',
    };
  });
  // Ein Titel ohne Bild und ohne Metadaten.
  list[13] = {'title': 'Ohne Daten'};
  return list;
}

HomeVm _vm({
  List<Map<String, dynamic>>? items,
  void Function(Map<String, dynamic>)? onHeroChanged,
  void Function(Map<String, dynamic>, String?, String?)? onHeroPlay,
  void Function(Map<String, dynamic>)? onOpenDetail,
  void Function(Map<String, dynamic>)? onToggleFavorite,
}) {
  final all = items ?? _items();
  return HomeVm(
    data: {
      'sections': [
        {
          'title': 'Beliebt diese Woche',
          'items': all.take(7).toList(),
        },
        {
          'title': 'Neue Serien',
          // Duplikat absichtlich: darf nicht zu einer zweiten Kachel führen.
          'items': [all.first, ...all.skip(7)],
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
    onHeroPlay: onHeroPlay ?? (_, __, ___) {},
    onHeroChanged: onHeroChanged ?? (_) {},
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
    toggleFavorite: onToggleFavorite ?? (_) {},
    toggleSeen: (_) {},
    setRating: (_, __) {},
    setNote: (_, __) {},
    onCastTap: (_) {},
    onPlayEpisode: (_, __) {},
  );
}

Future<void> _pump(WidgetTester tester, HomeVm vm) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: NetflixHomeView(vm: vm)),
  ));
  await tester.pumpAndSettle();
}

Finder _card(int i) => find.byKey(ValueKey('fan-card-$i'));

Finder _heroText(String text) => find.descendant(
      of: find.byKey(const Key('nf-hero-stage')),
      matching: find.text(text),
    );

String _heroImageUrl(WidgetTester tester) {
  final images = tester.widgetList<Image>(
    find.descendant(
      of: find.byKey(const Key('nf-hero-stage')),
      matching: find.byType(Image),
    ),
  );
  final provider = images.single.image;
  final network = provider is ResizeImage ? provider.imageProvider : provider;
  return (network as NetworkImage).url;
}

double _centerOf(WidgetTester tester, int index) =>
    tester.getRect(_card(index)).center.dx;

void main() {
  testWidgets('Auswahl aktualisiert Hero-Bild, Titel, Beschreibung und Metadaten',
      (tester) async {
    Map<String, dynamic>? changed;
    await _pump(tester, _vm(onHeroChanged: (i) => changed = i));
    expect(_heroText('Titel 0'), findsOneWidget);
    expect(_heroImageUrl(tester), 'https://example.org/b0.jpg');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();

    expect(_heroText('Titel 1'), findsOneWidget);
    expect(_heroText('Beschreibung 1'), findsOneWidget);
    expect(_heroText('2021'), findsOneWidget);
    expect(_heroText('Komödie'), findsOneWidget);
    expect(_heroText('FILM'), findsOneWidget);
    expect(_heroImageUrl(tester), 'https://example.org/b1.jpg');
    expect(changed?['title'], 'Titel 1');
    expect((_centerOf(tester, 1) - tester.view.physicalSize.width / 2 /
            tester.view.devicePixelRatio)
        .abs(), lessThan(1.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hero-Bild fuellt den Container, Titel unter der Navigation',
      (tester) async {
    await _pump(tester, _vm());
    final stage = find.byKey(const Key('nf-hero-stage'));
    final stageRect = tester.getRect(stage);
    final imageRect = tester.getRect(
        find.descendant(of: stage, matching: find.byType(Image)));
    expect((imageRect.width - stageRect.width).abs(), lessThan(1.0),
        reason: 'Hero-Bild muss die volle Breite fuellen');
    expect((imageRect.height - stageRect.height).abs(), lessThan(1.0),
        reason: 'Hero-Bild muss die volle Hoehe fuellen');
    final navBottom = tester.getRect(find.text('Startseite')).bottom;
    final titleTop = tester.getRect(_heroText('Titel 0')).top;
    expect(titleTop, greaterThan(navBottom),
        reason: 'Titel darf nicht von der Navigation verdeckt werden');

    // Grosses Fenster: hier trat previously ein schwarzer Bildrand auf.
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    await tester.pumpAndSettle();
    final wideRect = tester.getRect(stage);
    final wideImage = tester.getRect(
        find.descendant(of: stage, matching: find.byType(Image)));
    expect((wideImage.width - wideRect.width).abs(), lessThan(1.0),
        reason: 'kein schwarzer Bildrand bei 1600px');
    expect((wideImage.height - wideRect.height).abs(), lessThan(1.0));
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Nachbarposter ueberlappen nur dezent', (tester) async {
    await _pump(tester, _vm());
    final a = tester.getRect(_card(1));
    final b = tester.getRect(_card(2));
    final overlap = a.right - b.left;
    expect(overlap, lessThan(a.width * 0.12),
        reason: 'zu starke Ueberlappung der Poster');
  });

  testWidgets('Hero-Hoehe bleibt beim Wechsel stabil', (tester) async {
    await _pump(tester, _vm());
    final before = tester.getRect(find.byKey(const Key('nf-hero-stage')));
    await tester.tap(_card(3));
    await tester.pumpAndSettle();
    final after = tester.getRect(find.byKey(const Key('nf-hero-stage')));
    expect(after.width, before.width);
    expect(after.height, before.height);
    expect(after.top, before.top);
    // Weiche Überblendung vorhanden, keine abrupt getauschte Image-Widgets.
    expect(find.descendant(
        of: find.byKey(const Key('nf-hero-stage')),
        matching: find.byType(AnimatedSwitcher)), findsNWidgets(2));
  });

  testWidgets('Hero-Buttons wirken auf den ausgewählten Film', (tester) async {
    Map<String, dynamic>? played;
    String? opened;
    Map<String, dynamic>? favorited;
    await _pump(tester, _vm(
      onHeroPlay: (item, url, label) => played = item,
      onOpenDetail: (item) => opened = item['title']?.toString(),
      onToggleFavorite: (item) => favorited = item,
    ));
    await tester.tap(_card(2));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Abspielen'));
    await tester.pumpAndSettle();
    expect(played?['title'], 'Titel 2');

    await tester.tap(find.widgetWithText(ElevatedButton, 'Meine Liste'));
    await tester.pumpAndSettle();
    expect(favorited?['title'], 'Titel 2');

    await tester.tap(find.widgetWithText(TextButton, 'Details'));
    await tester.pumpAndSettle();
    expect(opened, 'Titel 2');
  });

  testWidgets('Navigation erreicht alle Eintraege ohne Duplikate',
      (tester) async {
    await _pump(tester, _vm());
    final mid = tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
    for (var i = 0; i < 14; i++) {
      expect(_card(i), findsOneWidget, reason: 'Kachel $i fehlt');
      expect((_centerOf(tester, i) - mid).abs(), lessThan(1.0));
      if (i < 13) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
    }
    // Keine 12er-Begrenzung und kein Duplikat: genau 14 Kacheln.
    expect(_card(14), findsNothing);
  });

  testWidgets('Serie wird als Serie behandelt (Poster als Bild-Fallback)',
      (tester) async {
    Map<String, dynamic>? opened;
    await _pump(tester, _vm(onOpenDetail: (i) => opened = i));
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
    }
    expect(_heroText('Titel 12'), findsOneWidget);
    expect(_heroText('SERIE'), findsOneWidget);
    expect(_heroText('FILM'), findsNothing);
    expect(_heroImageUrl(tester), 'https://example.org/b12.jpg');
    await tester.tap(find.widgetWithText(TextButton, 'Details'));
    await tester.pumpAndSettle();
    expect(opened?['media_type'], 'tv');
  });

  testWidgets('Fehlende Bilder und Metadaten fuehren zu keinem Fehler',
      (tester) async {
    await _pump(tester, _vm());
    for (var i = 0; i < 13; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
    }
    expect(_heroText('Ohne Daten'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('nf-hero-stage')), findsOneWidget);
  });

  testWidgets('Nachladen behält Auswahl und erzeugt keine Duplikate',
      (tester) async {
    await _pump(tester, _vm());
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_heroText('Titel 1'), findsOneWidget);

    // Neue Datencharge: vorne eingefuegter Titel + bereits vorhandener Titel.
    final extra = <String, dynamic>{
      'title': 'Neu vorne',
      'poster_url': 'https://example.org/new.jpg',
      'backdrop_url': 'https://example.org/newb.jpg',
      'media_type': 'movie',
    };
    final items = [extra, ..._items().skip(1)];
    await _pump(tester, _vm(items: items));

    expect(find.text('Neu vorne').evaluate().length, lessThanOrEqualTo(2));
    expect(_heroText('Titel 1'), findsOneWidget,
        reason: 'Auswahl muss beim Nachladen erhalten bleiben');
    final mid = tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
    // Die Auswahl ist jetzt Index 1 (0 = neu vorne, 1 = Titel 1).
    expect((_centerOf(tester, 1) - mid).abs(), lessThan(1.0));
  });
}
