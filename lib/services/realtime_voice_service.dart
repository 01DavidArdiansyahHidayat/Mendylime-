import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;

/// Sesi suara dua arah menggunakan OpenAI Realtime melalui WebRTC.
/// API key permanen tetap berada di backend; aplikasi hanya menerima token singkat.
class RealtimeVoiceService {
  RealtimeVoiceService._();
  static final RealtimeVoiceService instance = RealtimeVoiceService._();

  static const String _configuredBaseUrl = String.fromEnvironment('MENDYLIME_API_BASE_URL', defaultValue: '');
  String get _baseUrl => _configuredBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
  RTCPeerConnection? _peer;
  MediaStream? _localStream;
  bool get isActive => _peer != null;

  Future<void> start() async {
    if (_baseUrl.trim().isEmpty) throw StateError('MENDYLIME_API_BASE_URL belum diatur.');
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) throw StateError('Masuk dengan akun terverifikasi untuk memakai AI suara.');
    final idToken = await user.getIdToken();
    final tokenResponse = await http.post(
      Uri.parse('$_baseUrl/realtime-token'),
      headers: {'Authorization': 'Bearer $idToken', 'Content-Type': 'application/json'},
    ).timeout(const Duration(seconds: 25));
    if (tokenResponse.statusCode < 200 || tokenResponse.statusCode >= 300) {
      throw StateError(_readError(tokenResponse.body, 'Gagal menyiapkan token AI suara.'));
    }
    final ephemeral = (jsonDecode(tokenResponse.body) as Map<String, dynamic>)['value']?.toString();
    if (ephemeral == null || ephemeral.isEmpty) throw StateError('Token sesi suara kosong.');

    await Helper.setSpeakerphoneOn(true);
    final peer = await createPeerConnection({'iceServers': [{'urls': 'stun:stun.l.google.com:19302'}]});
    _peer = peer;
    _localStream = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': false});
    for (final track in _localStream!.getAudioTracks()) {
      await peer.addTrack(track, _localStream!);
    }
    final offer = await peer.createOffer();
    await peer.setLocalDescription(offer);
    await _waitForIceGathering(peer);
    final localDescription = await peer.getLocalDescription();
    final sdp = localDescription?.sdp ?? offer.sdp;
    if (sdp == null || sdp.isEmpty) throw StateError('SDP audio tidak berhasil dibuat.');
    final answer = await http.post(
      Uri.parse('https://api.openai.com/v1/realtime/calls'),
      headers: {'Authorization': 'Bearer $ephemeral', 'Content-Type': 'application/sdp'},
      body: sdp,
    ).timeout(const Duration(seconds: 40));
    if (answer.statusCode < 200 || answer.statusCode >= 300) {
      throw StateError('Koneksi Realtime gagal (${answer.statusCode}): ${answer.body}');
    }
    await peer.setRemoteDescription(RTCSessionDescription(answer.body, 'answer'));
  }

  Future<void> _waitForIceGathering(RTCPeerConnection peer) async {
    if (await peer.getIceGatheringState() == RTCIceGatheringState.RTCIceGatheringStateComplete) return;
    final completer = Completer<void>();
    peer.onIceGatheringState = (state) {
      if (state == RTCIceGatheringState.RTCIceGatheringStateComplete && !completer.isCompleted) {
        completer.complete();
      }
    };
    if (await peer.getIceGatheringState() == RTCIceGatheringState.RTCIceGatheringStateComplete && !completer.isCompleted) {
      completer.complete();
    }
    await completer.future.timeout(const Duration(seconds: 12));
  }

  String _readError(String body, String fallback) {
    try { return (jsonDecode(body) as Map)['error']?.toString() ?? fallback; }
    catch (_) { return fallback; }
  }

  Future<void> stop() async {
    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final track in stream.getTracks()) { await track.stop(); }
      await stream.dispose();
    }
    final peer = _peer;
    _peer = null;
    await peer?.close();
    await Helper.setSpeakerphoneOn(false);
  }
}
