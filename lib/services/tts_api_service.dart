
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class TtsApiService {
  TtsApiService._();

  static final TtsApiService instance = TtsApiService._();

  static const String _configuredBaseUrl = String.fromEnvironment(
    'MENDYLIME_API_BASE_URL',
    defaultValue: '',
  );

  final AudioPlayer _player = AudioPlayer();

  String get _baseUrl =>
      _configuredBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<void> speak(String text) async {
    final cleanText = text.trim();

    if (cleanText.isEmpty) return;

    if (!isConfigured) {
      throw Exception('Backend AI belum dikonfigurasi.');
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token Firebase tidak tersedia.');
    }

    final response = await http
        .post(
          Uri.parse('$_baseUrl/tts'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'text': cleanText}),
        )
        .timeout(const Duration(seconds: 100));

    if (response.statusCode != 200) {
      var message = 'Gagal menghasilkan audio.';

      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['error'] != null) {
          message = data['error'].toString();
        }
      } catch (_) {
        // Respons server bukan JSON.
      }

      throw Exception(message);
    }

    if (response.bodyBytes.isEmpty) {
      throw Exception('Audio yang diterima kosong.');
    }

    await _player.stop();

    await _player.play(
      BytesSource(
        response.bodyBytes,
        mimeType: 'audio/mpeg',
      ),
      volume: 1.0,
    );
  }

  Future<void> stop() async {
    await _player.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
