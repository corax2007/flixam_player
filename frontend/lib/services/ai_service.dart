import 'dart:convert';
import 'package:http/http.dart' as http;

/// Waehlt aus einer Liste von Filmen den aehnlichsten zum ausgewaehlten Titel.
/// Verwendet die DeepSeek Chat-API; der Key kommt aus den Flixam-Einstellungen.
class AiService {
  static const String endpoint = 'https://api.deepseek.com/chat/completions';

  static final AiService instance = AiService._();
  AiService._();

  Future<Map<String, dynamic>?> pickSimilar({
    required Map<String, dynamic> source,
    required List<Map<String, dynamic>> candidates,
    required String apiKey,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw const FormatException('Kein DeepSeek-API-Key hinterlegt');
    }
    if (candidates.isEmpty) return null;

    final buffer = StringBuffer();
    for (final c in candidates.take(120)) {
      final genres = (c['genres'] as List?)?.join(', ') ?? '';
      final overview = (c['overview']?.toString() ?? '').replaceAll('\n', ' ');
      buffer.writeln(
        '- ${c['title']} (${c['year'] ?? ''}) | $genres | '
        '${overview.length > 140 ? overview.substring(0, 140) : overview}',
      );
    }

    final prompt = '''
Du bist ein Filmberater. Der Nutzer hat diesen Film ausgewaehlt:
Titel: ${source['title'] ?? ''}
Jahr: ${source['year'] ?? ''}
Genres: ${(source['genres'] as List?)?.join(', ') ?? ''}
Handlung: ${source['overview'] ?? ''}

Waehle aus der folgenden Liste GENAU EINEN Film, der von Genre und Handlung
am besten dazu passt. Antworte NUR mit dem exakten Titel aus der Liste, ohne
Erklaerung und ohne Nummerierung.

$buffer''';

    final response = await http.post(
      Uri.parse(endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $key',
      },
      body: jsonEncode({
        'model': 'deepseek-chat',
        'messages': [
          {'role': 'system', 'content': 'Du antwortest nur mit einem Filmtitel.'},
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.2,
        'max_tokens': 80,
        'stream': false,
      }),
    ).timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      final body = response.body.length > 180
          ? response.body.substring(0, 180)
          : response.body;
      throw HttpExceptionWithBody(response.statusCode, body);
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content =
        (data['choices'] as List?)?.firstOrNull?['message']?['content'];
    final raw = (content?.toString() ?? '').trim();
    var answer = raw
        .replaceFirst(RegExp(r'^\s*\d+[\.\)]\s*'), '')
        .replaceAll(RegExp(r'^[\s"]+'), '')
        .replaceAll(RegExp(r'[\s"]+$'), '')
        .trim();

    for (final c in candidates) {
      if ((c['title']?.toString() ?? '') == answer) return c;
    }
    final lower = answer.toLowerCase();
    for (final c in candidates) {
      final t = (c['title']?.toString() ?? '').toLowerCase();
      if (t.contains(lower) || lower.contains(t)) return c;
    }
    return null;
  }
}

class HttpExceptionWithBody implements Exception {
  final int status;
  final String body;
  const HttpExceptionWithBody(this.status, this.body);

  @override
  String toString() => 'DeepSeek HTTP $status: $body';
}
