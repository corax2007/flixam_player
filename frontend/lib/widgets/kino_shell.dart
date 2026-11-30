import 'package:flutter/material.dart';
import 'tv_focusable.dart';

const kinoGreen = Color(0xFF3BB58E);
const kinoBg = Color(0xFF0B100E);
const kinoCard = Color(0xFF121917);
const kinoText = Color(0xFFF2F5F2);
const kinoMuted = Color(0xFF8E9A93);

/// Gemeinsame linke Navigation des Kino-Designs. Wird von der Home-Seite
/// und von der Kino-Hülle für alle anderen Seiten verwendet.
class KinoNav {
  final String activeView;
  final void Function(String view) onNavigate;
  final VoidCallback onSettings;
  final void Function(String query) onSearch;

  const KinoNav({
    required this.activeView,
    required this.onNavigate,
    required this.onSettings,
    required this.onSearch,
  });

  Widget buildRail(bool compact) {
    final nav = <Map<String, dynamic>>[
      {'icon': Icons.dashboard_outlined, 'label': 'Dashboard', 'view': 'home'},
      {'icon': Icons.search, 'label': 'Suche', 'view': 'search'},
      {'icon': Icons.movie_outlined, 'label': 'Filme', 'view': 'movies'},
      {'icon': Icons.theaters_outlined, 'label': 'Vorstellungen', 'view': 'series'},
      {'icon': Icons.playlist_play, 'label': 'Playlist', 'view': 'playlist'},
      {'icon': Icons.favorite_border, 'label': 'Favoriten', 'view': 'favorites'},
      {'icon': Icons.play_circle_outline, 'label': 'Fortsetzen', 'view': 'resume'},
      {'icon': Icons.file_download_outlined, 'label': 'Downloads', 'view': 'downloads'},
      {'icon': Icons.live_tv_outlined, 'label': 'Live TV', 'view': 'live'},
      {'icon': Icons.storage_outlined, 'label': 'Addon-Bestand', 'view': 'addon'},
    ];
    return Container(
      width: compact ? 66 : 220,
      margin: const EdgeInsets.all(12),
      padding:
          EdgeInsets.symmetric(vertical: 18, horizontal: compact ? 8 : 14),
      decoration: BoxDecoration(
        color: kinoCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_florist, color: kinoGreen, size: compact ? 20 : 24),
              if (!compact) ...[
                const SizedBox(width: 8),
                const Text(
                  'FLIXAM',
                  style: TextStyle(
                    color: kinoText,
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
                      color: kinoMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4)),
            ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: nav.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (ctx, i) {
                final e = nav[i];
                final view = e['view'] as String;
                final active = activeView == view ||
                    (view == 'home' && activeView.isEmpty);
                return TvFocusable(
                  onTap: () => view == 'search'
                      ? onSearch('')
                      : onNavigate(view),
                  builder: (focused) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                    decoration: BoxDecoration(
                      color: active || focused
                          ? kinoGreen.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(e['icon'] as IconData,
                            size: 18,
                            color: active || focused ? kinoGreen : kinoMuted),
                        if (!compact) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              e['label'] as String,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: active || focused ? kinoText : kinoMuted,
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
                      color: kinoMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4)),
            ),
            _sideItem(Icons.settings_outlined, 'Einstellungen', onSettings),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [kinoGreen.withValues(alpha: 0.22), Colors.transparent],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Flixam',
                          style: TextStyle(
                              color: kinoText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      Spacer(),
                      Text('Premium',
                          style: TextStyle(color: kinoGreen, fontSize: 9)),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text('Alle Quellen, ein Player.',
                      style: TextStyle(color: kinoMuted, fontSize: 9)),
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
            Icon(icon, size: 18, color: focused ? kinoGreen : kinoMuted),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: focused ? kinoText : kinoMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

/// Kino-Rahmen für alle Seiten außer der Home-Seite. Der Inhalt (inkl. aller
/// Daten und Aktionen) bleibt der bestehende Seiteninhalt.
class KinoShell extends StatelessWidget {
  final String title;
  final Widget child;
  final KinoNav nav;
  final TextEditingController searchCtrl;
  final void Function(String query) onSearch;
  final VoidCallback onRefresh;
  final VoidCallback onSettings;

  const KinoShell({
    super.key,
    required this.title,
    required this.child,
    required this.nav,
    required this.searchCtrl,
    required this.onSearch,
    required this.onRefresh,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 1000;
    return Scaffold(
      backgroundColor: kinoBg,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          nav.buildRail(compact),
          SizedBox(width: compact ? 10 : 20),
          Expanded(
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: kinoText,
                                fontSize: compact ? 20 : 26,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TvFocusable(
                          onTap: onRefresh,
                          builder: (focused) => CircleAvatar(
                            radius: 19,
                            backgroundColor:
                                focused ? kinoGreen.withValues(alpha: 0.25) : kinoCard,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: 'Aktualisieren',
                              icon: const Icon(Icons.refresh, size: 17),
                              color: kinoText,
                              onPressed: onRefresh,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: compact ? 170 : 270,
                          height: 38,
                          child: TextField(
                            controller: searchCtrl,
                            style: const TextStyle(color: kinoText, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: 'Suche...',
                              hintStyle: const TextStyle(
                                  color: kinoMuted, fontSize: 12),
                              prefixIcon: const Icon(Icons.search,
                                  size: 17, color: kinoMuted),
                              filled: true,
                              fillColor: kinoCard,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(19),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: onSearch,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TvFocusable(
                          onTap: onSettings,
                          builder: (focused) => CircleAvatar(
                            radius: 19,
                            backgroundColor:
                                focused ? kinoGreen.withValues(alpha: 0.25) : kinoCard,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: 'Einstellungen',
                              icon: const Icon(Icons.settings_outlined, size: 17),
                              color: kinoText,
                              onPressed: onSettings,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
