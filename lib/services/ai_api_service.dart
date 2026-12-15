import 'dart:convert';
import 'package:http/http.dart' as http;

/// Klien AI Mendylime. API key hanya disimpan pada backend, tidak di aplikasi.
class AiApiService {
  AiApiService._();
  static final AiApiService instance = AiApiService._();

  static const String _configuredBaseUrl = String.fromEnvironment(
    'MENDYLIME_API_BASE_URL',
    defaultValue: '',
  );
  String get _baseUrl => _configuredBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  bool get isConfigured => _baseUrl.trim().isNotEmpty;

  Future<String> sendMessage({
    required String message,
    List<Map<String, String>> history = const [],
    String? firebaseIdToken,
  }) async {
    if (!isConfigured) {
      throw const AiApiException(
        'Server AI belum dikonfigurasi. Atur MENDYLIME_API_BASE_URL dan deploy backend terlebih dahulu.',
      );
    }

    final headers = <String, String>{'Content-Type': 'application/json'};
    if (firebaseIdToken != null && firebaseIdToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $firebaseIdToken';
    }

    final response = await http
        .post(
          Uri.parse('$_baseUrl/chat'),
          headers: headers,
          body: jsonEncode({'message': message, 'history': history}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = 'Server AI mengembalikan status ${response.statusCode}.';
      try {
        detail = (jsonDecode(response.body) as Map)['error']?.toString() ?? detail;
      } catch (_) {}
      throw AiApiException(detail);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final answer = (data['reply'] ?? '').toString().trim();
    if (answer.isEmpty) throw const AiApiException('AI belum memberikan jawaban. Coba lagi.');
    return answer;
  }
}

class AiApiException implements Exception {
  final String message;
  const AiApiException(this.message);
  @override
  String toString() => message;
}
