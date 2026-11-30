import 'package:flutter/material.dart';
import 'tv_theme.dart';

/// Leichtgewichtiges UI-Modell. Enthält nur bereits vorhandene Daten.
class TvItem {
  final Map<String, dynamic> raw;
  const TvItem(this.raw);

  String get title => raw['title']?.toString() ?? '';
  String get year => raw['year']?.toString() ?? '';
  String get overview => raw['overview']?.toString() ?? '';
  String get poster => raw['poster_url']?.toString() ?? '';
  String get backdrop => raw['backdrop_url']?.toString() ?? '';
  String get url => raw['url']?.toString() ?? '';
  String get mediaType => raw['media_type']?.toString() ?? '';
  String get fsk => raw['fsk']?.toString() ?? '';
  dynamic get rating => raw['rating'];
  List<String> get genres =>
      (raw['genres'] as List?)?.map((g) => g.toString()).toList() ?? [];

  String get episodeLabel {
    final s = raw['season'];
    final e = raw['episode'];
    if (s == null || e == null) return '';
    return 'S${s.toString().padLeft(2, '0')} E${e.toString().padLeft(2, '0')}';
  }

  double get progress {
    final pos = raw['_pos'];
    final dur = raw['_dur'];
    if (pos is! num || dur is! num || dur <= 0) return 0;
    return (pos / dur).clamp(0.0, 1.0).toDouble();
  }
}

class TvLane {
  final String title;
  final List<TvItem> items;
  final bool wide;
  const TvLane({
    required this.title,
    required this.items,
    this.wide = false,
  });
}

/// Alle Callbacks zeigen auf bestehende Methoden der HomePage.
class TvCallbacks {
  final void Function(TvItem item) onPlay;
  final void Function(TvItem item) onToggleFavorite;
  final void Function(TvItem item) onToggleSeen;
  final void Function(TvItem item) onTrailer;
  final void Function(int? providerId) onProviderSelected;
  final void Function(String query) onSearch;
  final void Function(String view) onNavigate;
  final VoidCallback onSettings;
  final VoidCallback onRefresh;

  const TvCallbacks({
    required this.onPlay,
    required this.onToggleFavorite,
    required this.onToggleSeen,
    required this.onTrailer,
    required this.onProviderSelected,
    required this.onSearch,
    required this.onNavigate,
    required this.onSettings,
    required this.onRefresh,
  });
}

class TvHomeData {
  final TvItem? hero;
  final List<TvLane> lanes;
  final List<Map<String, dynamic>> providers;
  final int? selectedProviderId;
  final bool vpnActive;
  final String? traktStatus;
  final bool Function(TvItem item) isFavorite;
  final bool Function(TvItem item) isSeen;
  final int Function(String title) ratingOf;

  const TvHomeData({
    required this.hero,
    required this.lanes,
    required this.providers,
    required this.selectedProviderId,
    required this.vpnActive,
    required this.traktStatus,
    required this.isFavorite,
    required this.isSeen,
    required this.ratingOf,
  });
}

/// Kleine Status-Pille mit Logo-Text (z. B. NETFLIX, 4K UHD, TRAKT).
class TvBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final bool filled;
  const TvBadge({
    super.key,
    required this.label,
    this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? FlixamTvTheme.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: filled
          ? BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(6),
            )
          : FlixamTvTheme.badgeBox(),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: filled ? FlixamTvTheme.canvas : c,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
