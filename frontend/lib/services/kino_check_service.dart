import 'dart:convert';
import 'package:http/http.dart' as http;

/// Zweiter Trailer-Anbieter (Fallback): KinoCheck liefert deutsche Trailer
/// als YouTube-Key. Die Wiedergabe läuft weiter über das bestehende
/// `youtube://`-Format – es wird nur der Key ergänzt.
class KinoCheckService {
  static final KinoCheckService instance = KinoCheckService._();
  KinoCheckService._();

  final Map<String, String?> _cache = {};

  Future<String?> trailerKey({
    required dynamic tmdbId,
    String mediaType = 'movie',
  }) async {
    if (tmdbId == null) return null;
    final cacheKey = '$mediaType|$tmdbId';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey];

    final path = mediaType == 'tv' ? 'shows' : 'movies';
    try {
      final uri = Uri.parse('https://api.kinocheck.com/$path').replace(
        queryParameters: {
          'tmdb_id': tmdbId.toString(),
          'language': 'de',
        },
      );
      final r = await http.get(uri).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body) as Map<String, dynamic>;
        final trailer = j['trailer'] as Map<String, dynamic>?;
        final key = trailer?['youtube_video_id']?.toString() ?? '';
        final result = key.isEmpty ? null : key;
        _cache[cacheKey] = result;
        return result;
      }
    } catch (_) {}
    _cache[cacheKey] = null;
    return null;
  }
}
