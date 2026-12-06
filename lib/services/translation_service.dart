import 'dart:convert';
import 'package:http/http.dart' as http;

class TranslationService {
  static Future<String?> translate(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    try {
      final uri = Uri.parse(
        'https://translate.googleapis.com/translate_a/single'
        '?client=gtx&sl=auto&tl=en&dt=t&q=${Uri.encodeComponent(trimmed)}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      final parts = decoded[0] as List;
      final buffer = StringBuffer();
      for (final part in parts) {
        if (part is List && part.isNotEmpty && part[0] is String) {
          buffer.write(part[0] as String);
        }
      }
      final result = buffer.toString().trim();
      if (result.isEmpty) return null;
      // Only suppress if exactly the same (case-insensitive) — means already English
      if (result.toLowerCase() == trimmed.toLowerCase()) return null;
      return result;
    } catch (_) {
      return null;
    }
  }
}
