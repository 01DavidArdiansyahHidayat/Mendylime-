
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Klien AI Mendylime.
/// Pemrosesan AI dilakukan oleh backend lokal menggunakan Ollama.
class AiApiService {
  AiApiService._();

  static final AiApiService instance = AiApiService._();

  static const String _configuredBaseUrl = String.fromEnvironment(
    'MENDYLIME_API_BASE_URL',
    defaultValue: '',
  );

  String get _baseUrl =>
      _configuredBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<String> sendMessage({
    required String message,
    List<Map<String, String>> history = const [],
    String? firebaseIdToken,
  }) async {
    if (!isConfigured) {
      throw const AiApiException(
        'Server AI belum dikonfigurasi. '
        'Jalankan aplikasi dengan alamat backend Mendylime.',
      );
    }

    if (message.trim().isEmpty) {
      throw const AiApiException('Pesan tidak boleh kosong.');
    }

    if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
      throw const AiApiException(
        'Sesi login Firebase tidak ditemukan. Silakan login kembali.',
      );
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $firebaseIdToken',
    };

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/chat'),
            headers: headers,
            body: jsonEncode({
              'message': message.trim(),
              'history': history,
            }),
          )
          .timeout(const Duration(seconds: 180));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String detail =
            'Server AI mengembalikan status ${response.statusCode}.';

        try {
          final decoded = jsonDecode(response.body);

          if (decoded is Map) {
            detail = decoded['error']?.toString() ?? detail;
          }
        } catch (_) {}

        throw AiApiException(detail);
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const AiApiException(
          'Format jawaban dari server AI tidak valid.',
        );
      }

      final answer = (decoded['reply'] ?? '').toString().trim();

      if (answer.isEmpty) {
        throw const AiApiException(
          'AI belum memberikan jawaban. Silakan coba lagi.',
        );
      }

      return answer;
    } on AiApiException {
      rethrow;
    } catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const AiApiException(
          'AI membutuhkan waktu terlalu lama. '
          'Periksa koneksi Wi-Fi dan coba kembali.',
        );
      }

      throw AiApiException(
        'Tidak dapat menghubungi server AI. '
        'Pastikan backend Mendylime sedang berjalan. Detail: $error',
      );
    }
  }
}

class AiApiException implements Exception {
  final String message;

  const AiApiException(this.message);

  @override
  String toString() => message;
}
