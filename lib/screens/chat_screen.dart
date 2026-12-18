
import 'dart:async';
import '../services/tts_api_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:firebase_auth/firebase_auth.dart';

import '../data/app_store.dart';
import '../data/content.dart';
import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/ai_api_service.dart';
import '../services/professional_chat_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

/// Halaman chat dengan AppBar, dipakai dari menu Bantuan & Rujukan.
class ChatScreen extends StatelessWidget {
  final String jenis;

  const ChatScreen({super.key, required this.jenis});

  @override
  Widget build(BuildContext context) {
    final judul = jenis == 'ai' ? 'Teman Cerita AI' : 'Chat Profesional';

    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: SafeArea(
        child: ChatBody(jenis: jenis),
      ),
    );
  }
}

/// Isi percakapan. Dipakai di tab Teman AI dan di ChatScreen.
class ChatBody extends StatefulWidget {
  final String jenis;

  const ChatBody({super.key, required this.jenis});

  @override
  State<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends State<ChatBody> {
  final _pesan = TextEditingController();

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  String? _psikologId;

  bool _voiceReady = false;
  bool _listening = false;
  bool _sendingAi = false;

  // Mode percakapan suara otomatis menggunakan Ollama.
  bool _realtimeActive = false;
  bool _realtimeBusy = false;

  // Mencegah satu hasil suara terkirim lebih dari sekali.
  bool _voiceResultHandled = false;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _professionalSubscription;

  @override
  void initState() {
    super.initState();

    final tersedia = appStore.psikologAktif;
    if (tersedia.isNotEmpty) {
      _psikologId = tersedia.first.id;
    }

    _initVoice();
    _watchProfessionalChat();
  }

  bool get _isAi => widget.jenis == 'ai';

@override
  void dispose() {
    _realtimeActive = false;
    _speech.stop();
    _tts.stop();
    TtsApiService.instance.stop();
    _professionalSubscription?.cancel();
    _pesan.dispose();
    super.dispose();
  }

  // ============================================================
  // SINKRONISASI CHAT PROFESIONAL
  // ============================================================

  void _watchProfessionalChat() {
    _professionalSubscription?.cancel();

    if (_isAi || Firebase.apps.isEmpty) return;

    final student = appStore.currentUser;
    final psychologistId = _psikologId;

    if (student == null || psychologistId == null) return;

    _professionalSubscription = ProfessionalChatService.instance
        .watchMessages(student.id, psychologistId)
        .listen(
      (snapshot) {
        final remote = snapshot.docs.map((doc) {
          final data = doc.data();

          return <String, dynamic>{
            ...data,
            'id': doc.id,
          };
        }).toList();

        appStore.mergeCloudProfessionalMessages(
          student.id,
          psychologistId,
          remote,
        );
      },
      onError: (error) {
        debugPrint('Sinkronisasi chat profesional gagal: $error');
      },
    );
  }

  // ============================================================
  // PENGATURAN SUARA
  // ============================================================

  Future<void> _initVoice() async {
    try {
      _voiceReady = await _speech.initialize(
        onStatus: (status) {
          debugPrint('Status speech recognition: $status');

          if (status == 'done' || status == 'notListening') {
            if (mounted) {
              setState(() => _listening = false);
            }
          }
        },
        onError: (error) {
          debugPrint('Speech recognition error: $error');

          if (mounted) {
            setState(() => _listening = false);
          }
        },
      );

      // Pengaturan dasar suara bahasa Indonesia.
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.43);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      // Menunggu AI selesai berbicara sebelum mikrofon aktif kembali.
      await _tts.awaitSpeakCompletion(true);

      // Mengambil daftar suara yang tersedia di Chrome/Windows.
      final dynamic voicesData = await _tts.getVoices;

      final List<Map<String, dynamic>> voices = [];

      if (voicesData is List) {
        for (final voice in voicesData) {
          if (voice is Map) {
            voices.add(Map<String, dynamic>.from(voice));
          }
        }
      }

      debugPrint('========== DAFTAR SUARA TTS ==========');

      for (final voice in voices) {
        debugPrint(
          'Nama: ${voice['name']} | '
          'Locale: ${voice['locale']} | '
          'Gender: ${voice['gender']}',
        );
      }

      debugPrint('======================================');

      // Mencari suara berbahasa Indonesia.
      final suaraIndonesia = voices.where((voice) {
        final locale = (voice['locale'] ?? '')
            .toString()
            .toLowerCase()
            .replaceAll('_', '-');

        return locale == 'id-id' || locale.startsWith('id-');
      }).toList();

      if (suaraIndonesia.isNotEmpty) {
        // Memprioritaskan suara yang teridentifikasi perempuan.
        final suaraPerempuan = suaraIndonesia.where((voice) {
          final nama = (voice['name'] ?? '').toString().toLowerCase();
          final gender = (voice['gender'] ?? '').toString().toLowerCase();

          return gender.contains('female') ||
              nama.contains('female') ||
              nama.contains('woman') ||
              nama.contains('gadis') ||
              nama.contains('perempuan') ||
              nama.contains('siti');
        }).toList();

        // Jika tidak ditemukan suara perempuan, gunakan suara Indonesia
        // pertama sebagai pilihan sementara.
        final pilihan = suaraPerempuan.isNotEmpty
            ? suaraPerempuan.first
            : suaraIndonesia.first;

        final nama = pilihan['name']?.toString();
        final locale = pilihan['locale']?.toString();

        if (nama != null && locale != null) {
          await _tts.setVoice({
            'name': nama,
            'locale': locale,
          });

          debugPrint('SUARA TTS TERPILIH: $nama ($locale)');

          if (suaraPerempuan.isNotEmpty) {
            debugPrint('Suara perempuan Indonesia berhasil dipilih.');
          } else {
            debugPrint(
              'PERINGATAN: Belum ditemukan suara perempuan Indonesia. '
              'Suara Indonesia pertama digunakan sementara.',
            );
          }
        }
      } else {
        debugPrint(
          'Tidak ditemukan suara Indonesia. '
          'Periksa daftar suara yang tersedia di Chrome/Windows.',
        );
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('Inisialisasi suara gagal: $e');
      _voiceReady = false;
    }
  }

  Future<void> _ucapkan(String teks) async {
  if (teks.trim().isEmpty) return;

  try {
    await TtsApiService.instance.speak(teks.trim());
  } catch (e) {
    debugPrint('Gadis Neural TTS gagal: $e');

    // Menggunakan suara perangkat sebagai cadangan.
    if (_voiceReady) {
      try {
        await _tts.stop();
        await _tts.speak(teks.trim());
      } catch (fallbackError) {
        debugPrint('TTS cadangan gagal: $fallbackError');
      }
    }

    if (mounted) {
      tampilkanPesan(
        context,
        'Suara AI gagal diputar. Periksa koneksi dan backend.',
      );
    }
  }
}

  // ============================================================
  // DIKTE SUARA BIASA
  // ============================================================

  Future<void> _toggleVoice() async {
    if (!_isAi || _realtimeActive) return;

    if (_listening) {
      await _speech.stop();

      if (mounted) {
        setState(() => _listening = false);
      }

      return;
    }

    if (!_voiceReady) {
      await _initVoice();
    }

    if (!_voiceReady) {
      if (mounted) {
        tampilkanPesan(
          context,
          'Pengenalan suara tidak tersedia. Periksa izin mikrofon dan layanan speech perangkat.',
        );
      }
      return;
    }

    await _mulaiMendengarkan(percakapanOtomatis: false);
  }

  // ============================================================
  // PERCAKAPAN SUARA OTOMATIS DENGAN OLLAMA
  // ============================================================

  Future<void> _toggleRealtimeVoice() async {
    if (!_isAi || _realtimeBusy) return;

    setState(() => _realtimeBusy = true);

    try {
      if (_realtimeActive) {
        _realtimeActive = false;

        await _speech.stop();
        await _tts.stop();

        if (mounted) {
          setState(() {
            _listening = false;
            _realtimeActive = false;
          });

          tampilkanPesan(
            context,
            'Percakapan suara AI dihentikan.',
          );
        }
      } else {
        if (_sendingAi) {
          if (mounted) {
            tampilkanPesan(
              context,
              'Tunggu sampai AI selesai menjawab sebelum memulai percakapan suara.',
            );
          }
          return;
        }

        if (!_voiceReady) {
          await _initVoice();
        }

        if (!_voiceReady) {
          if (mounted) {
            tampilkanPesan(
              context,
              'Mikrofon atau pengenalan suara tidak tersedia. Periksa izin mikrofon Chrome.',
            );
          }
          return;
        }

        await _speech.stop();
        await _tts.stop();

        _realtimeActive = true;

        if (mounted) {
          setState(() {
            _realtimeActive = true;
            _listening = false;
          });
        }

        tampilkanPesan(
          context,
          'Percakapan suara aktif. Silakan berbicara.',
        );

        await _mulaiMendengarkan(percakapanOtomatis: true);
      }
    } catch (e) {
      debugPrint('Percakapan suara gagal: $e');

      _realtimeActive = false;

      await _speech.stop();
      await _tts.stop();

      if (mounted) {
        setState(() {
          _realtimeActive = false;
          _listening = false;
        });

        tampilkanPesan(
          context,
          'Percakapan suara belum dapat dimulai: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _realtimeBusy = false);
      }
    }
  }

  /// Memulai pengenalan suara.
  ///
  /// percakapanOtomatis = false:
  /// Pengguna berbicara, kemudian hasilnya dikirim sebagai satu pesan.
  ///
  /// percakapanOtomatis = true:
  /// Mikrofon akan aktif kembali setelah AI selesai menjawab.
  Future<void> _mulaiMendengarkan({
    required bool percakapanOtomatis,
  }) async {
    if (!mounted || !_voiceReady) return;

    if (percakapanOtomatis && !_realtimeActive) return;

    if (_sendingAi) return;

    try {
      _voiceResultHandled = false;

      await _speech.listen(
        localeId: 'id_ID',
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
        onResult: (result) {
          if (!mounted) return;

          final hasil = result.recognizedWords.trim();

          setState(() {
            _pesan.text = result.recognizedWords;
            _pesan.selection = TextSelection.fromPosition(
              TextPosition(offset: _pesan.text.length),
            );
          });

          if (!result.finalResult || hasil.isEmpty || _voiceResultHandled) {
            return;
          }

          _voiceResultHandled = true;

          _kirim(hasil, true);
        },
      );

      if (mounted) {
        setState(() => _listening = true);
      }
    } catch (e) {
      debugPrint('Gagal memulai mikrofon: $e');

      if (mounted) {
        setState(() => _listening = false);

        tampilkanPesan(
          context,
          'Tidak dapat mengaktifkan mikrofon. Periksa izin mikrofon browser.',
        );
      }
    }
  }

  /// Mengaktifkan kembali mikrofon setelah AI selesai berbicara.
  Future<void> _lanjutkanPercakapanSuara() async {
    if (!mounted || !_realtimeActive || _sendingAi) return;

    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted || !_realtimeActive || _sendingAi) return;

    await _mulaiMendengarkan(
      percakapanOtomatis: true,
    );
  }

  // ============================================================
  // MENGIRIM PESAN KE AI OLLAMA / CHAT PSIKOLOG
  // ============================================================

  Future<void> _kirim([
    String? teksCepat,
    bool dariSuara = false,
  ]) async {
    final teks = (teksCepat ?? _pesan.text).trim();

    if (teks.isEmpty || (_isAi && _sendingAi)) return;

    final lanjutSuara = _realtimeActive;

    _pesan.clear();

    if (_isAi) {
      appStore.addChat(
        jenis: 'ai',
        pengirim: 'user',
        teks: teks,
      );

      if (dariSuara || lanjutSuara) {
        await _speech.stop();

        if (mounted) {
          setState(() => _listening = false);
        }
      }

      if (pesanMengandungDarurat(teks)) {
        final cek = balasAi(teks);

        appStore.addChat(
          jenis: 'ai',
          pengirim: 'bot',
          teks: cek.teks,
        );

        await _ucapkan(cek.teks);

        if (lanjutSuara && mounted && _realtimeActive) {
          await _lanjutkanPercakapanSuara();
        }

        return;
      }

      if (mounted) {
        setState(() => _sendingAi = true);
      }

      try {
        String? token;

        if (Firebase.apps.isNotEmpty) {
          token = await FirebaseAuth.instance.currentUser?.getIdToken();
        }

        final history = appStore
            .chatOf('ai')
            .where(
              (m) => m.pengirim == 'user' || m.pengirim == 'bot',
            )
            .toList();

        final withoutCurrent = history.isNotEmpty
            ? history.sublist(0, history.length - 1)
            : history;

        final contextHistory = withoutCurrent.length > 12
            ? withoutCurrent.sublist(withoutCurrent.length - 12)
            : withoutCurrent;

        final reply = await AiApiService.instance.sendMessage(
          message: teks,
          firebaseIdToken: token,
          history: contextHistory.map((m) {
            return {
              'role': m.pengirim == 'bot' ? 'assistant' : 'user',
              'content': m.teks,
            };
          }).toList(),
        );

        appStore.addChat(
          jenis: 'ai',
          pengirim: 'bot',
          teks: reply,
        );

        await _ucapkan(reply);
      } catch (e) {
        debugPrint('AI Ollama gagal: $e');

        final offline = balasAi(teks);

        final pesan = 'Mode offline: ${offline.teks}\n\n'
            'AI lokal belum tersambung. Pastikan Ollama dan backend '
            'Mendylime sedang berjalan di komputer.';

        appStore.addChat(
          jenis: 'ai',
          pengirim: 'bot',
          teks: pesan,
        );

        if (mounted) {
          tampilkanPesan(
            context,
            'AI online belum tersambung. Menggunakan bantuan offline.',
          );
        }

        await _ucapkan(offline.teks);
      } finally {
        if (mounted) {
          setState(() => _sendingAi = false);
        }
      }

      if (lanjutSuara && mounted && _realtimeActive) {
        await _lanjutkanPercakapanSuara();
      }
    } else {
      // CHAT PROFESIONAL

      final mahasiswa = appStore.currentUser;
      final psikologId = _psikologId;

      if (mahasiswa == null || psikologId == null) {
        tampilkanPesan(
          context,
          'Belum ada psikolog aktif yang disetujui Admin.',
        );
        return;
      }

      appStore.addChatProfesional(
        mahasiswaId: mahasiswa.id,
        psikologId: psikologId,
        pengirim: 'user',
        teks: teks,
      );

      if (Firebase.apps.isNotEmpty) {
        try {
          final psychologist = appStore.users.firstWhere(
            (u) => u.id == psikologId,
          );

          await ProfessionalChatService.instance.send(
            studentUid: mahasiswa.id,
            psychologistUid: psychologist.id,
            senderUid: mahasiswa.id,
            senderRole: 'mahasiswa',
            text: teks,
            studentName: mahasiswa.nama,
            studentEmail: mahasiswa.email,
            psychologistName: psychologist.nama,
          );
        } catch (e) {
          if (mounted) {
            tampilkanPesan(
              context,
              'Pesan tersimpan lokal, tetapi sinkronisasi chat gagal: $e',
            );
          }
        }
      }

      if (pesanMengandungDarurat(teks)) {
        tampilkanPesan(
          context,
          'Jika dalam bahaya langsung, hubungi layanan darurat setempat. Chat ini bukan layanan darurat.',
        );
      }
    }
  }

  // ============================================================
  // STATUS DARURAT
  // ============================================================

  bool get _adaDarurat {
    final list = _isAi
        ? appStore.chatOf(widget.jenis)
        : (_psikologId == null || appStore.currentUser == null
            ? <ChatMessage>[]
            : appStore.chatProfesionalMahasiswa(
                appStore.currentUser!.id,
                _psikologId!,
              ));

    return list
        .where((m) => m.pengirim == 'user')
        .any((m) => pesanMengandungDarurat(m.teks));
  }

  String _jam(DateTime t) {
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }

  // ============================================================
  // GELEMBUNG CHAT
  // ============================================================

  Widget _gelembung(ChatMessage m) {
    final saya = m.pengirim == 'user';
    final dariAi = !saya;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment:
            saya ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (dariAi) ...[
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  saya ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.66,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: saya ? AppColors.tintStrong : AppColors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(saya ? 18 : 4),
                      bottomRight: Radius.circular(saya ? 4 : 18),
                    ),
                    border: saya ? null : Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    m.teks,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      height: 1.45,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _jam(m.waktu),
                      style: const TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11,
                      ),
                    ),
                    if (saya) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done_all,
                        size: 14,
                        color: AppColors.blue,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DIALOG BANTUAN DARURAT
  // ============================================================

  void _bantuanDarurat() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Bantuan darurat',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Jika kamu dalam bahaya atau merasa tidak aman, '
          'hubungi 112 sekarang. Kamu juga bisa menghubungi '
          'SEJIWA di 119 ext 8.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: '112'),
              );

              if (ctx.mounted) {
                Navigator.pop(ctx);
              }

              if (context.mounted) {
                tampilkanPesan(context, 'Nomor 112 disalin');
              }
            },
            child: const Text('Salin 112'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFORMASI AI
  // ============================================================

  void _infoAi() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Tentang Teman Cerita AI',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Teman Cerita AI hadir sebagai teman pendengar yang membantu '
          'menenangkan dan menyusun perasaanmu. AI tidak memberi diagnosis, '
          'tidak meresepkan obat, dan bukan pengganti psikolog atau psikiater.\n\n'
          'Saat online, pesan teks diproses melalui AI lokal Ollama '
          'dengan model Qwen 2.5 3B pada backend Mendylime. '
          'Fitur percakapan suara menggunakan pengenalan suara dan '
          'pembacaan jawaban AI.\n\n'
          'Hindari mengirim nama lengkap, alamat, kata sandi, atau '
          'informasi rahasia. Saat backend tidak tersedia, aplikasi '
          'menggunakan respons bantuan lokal berbasis aturan.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KARTU RUANG CURHAT
  // ============================================================

  Widget _kartuRuangCurhat() {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppColors.blue,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Ruang Curhat Suportif & Aman',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Teman Cerita AI hadir sebagai teman pendengar, '
            'bukan pengganti psikolog atau psikiater profesional.',
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Butuh penanganan darurat?',
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 12,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _bantuanDarurat,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(
                    color: AppColors.danger.withAlpha(120),
                  ),
                  backgroundColor: AppColors.danger.withAlpha(20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.call, size: 16),
                label: const Text(
                  'Bantuan Darurat',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KARTU AI
  // ============================================================

  Widget _kartuAi() {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.tintStrong,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.eco_outlined,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Teman Cerita AI',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(width: 6),
                    Text(
                      '24/7',
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2),
                Text(
                  'Siap mendengarkan tanpa menghakimi',
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tentang AI',
            onPressed: _infoAi,
            icon: const Icon(
              Icons.info_outline,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PILIH PSIKOLOG
  // ============================================================

  Widget _pilihPsikolog() {
    final daftar = appStore.psikologAktif;

    if (daftar.isEmpty) {
      return const NoticeBox(
        icon: Icons.info_outline,
        text: 'Belum ada psikolog yang disetujui Admin. '
            'Kamu dapat mencoba kembali nanti.',
      );
    }

    if (_psikologId == null || !daftar.any((p) => p.id == _psikologId)) {
      _psikologId = daftar.first.id;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        value: _psikologId,
        decoration: const InputDecoration(
          labelText: 'Pilih psikolog',
        ),
        items: daftar.map((p) {
          return DropdownMenuItem<String>(
            value: p.id,
            child: Text(
              '${p.nama}, ${p.bidangKeahlian}',
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: (id) {
          setState(() => _psikologId = id);
          _watchProfessionalChat();
        },
      ),
    );
  }

  // ============================================================
  // TAMPILAN UTAMA
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appStore,
      builder: (context, _) {
        final daftar = _isAi
            ? appStore.chatOf(widget.jenis)
            : (_psikologId == null || appStore.currentUser == null
                ? <ChatMessage>[]
                : appStore.chatProfesionalMahasiswa(
                    appStore.currentUser!.id,
                    _psikologId!,
                  ));

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                children: [
                  if (!_isAi) _pilihPsikolog(),
                  if (_isAi) _kartuRuangCurhat(),
                  if (_isAi) _kartuAi(),
                  if (_adaDarurat)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withAlpha(26),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.danger,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Darurat? Hubungi 112 atau SEJIWA '
                              'di 119 ext 8 sekarang.',
                              style: TextStyle(
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Daftar percakapan.
            Expanded(
              child: daftar.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyState(
                        icon:
                            _isAi ? Icons.forum_outlined : Icons.support_agent,
                        judul: _isAi ? 'Mulai percakapan' : 'Tulis pesanmu',
                        sub: _isAi
                            ? 'Ceritakan apa yang kamu rasakan. '
                                'Teman Cerita AI akan membantu '
                                'menenangkan dan menyusun pikiranmu.'
                            : 'Kirim pesan kepada psikolog yang dipilih. '
                                'Balasan muncul di percakapan ini '
                                'saat psikolog membalas.',
                      ),
                    )
                  : ListView(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        8,
                      ),
                      children: [
                        for (final m in daftar.reversed) _gelembung(m),
                      ],
                    ),
            ),

            // Saran pesan cepat.
            if (_isAi && daftar.isEmpty)
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: quickReplies.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    return ActionChip(
                      label: Text(quickReplies[i]),
                      backgroundColor: AppColors.white,
                      side: const BorderSide(
                        color: AppColors.border,
                      ),
                      onPressed:
                          _sendingAi ? null : () => _kirim(quickReplies[i]),
                    );
                  },
                ),
              ),

            // Kolom input dan tombol suara.
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
              color: AppColors.background,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesan,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _kirim(),
                      decoration: InputDecoration(
                        hintText: _listening
                            ? 'Mendengarkan suaramu...'
                            : 'Ceritakan apa yang kamu rasakan...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  if (_isAi) ...[
                    IconButton(
                      tooltip: _realtimeActive
                          ? 'Akhiri percakapan suara'
                          : 'Mulai percakapan suara',
                      onPressed: _realtimeBusy ? null : _toggleRealtimeVoice,
                      icon: _realtimeBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              _realtimeActive
                                  ? Icons.stop_circle_outlined
                                  : Icons.graphic_eq_rounded,
                              color: _realtimeActive
                                  ? AppColors.danger
                                  : AppColors.blue,
                            ),
                    ),

                    IconButton(
                      tooltip: _listening ? 'Hentikan dikte' : 'Dikte pesan',
                      onPressed: _realtimeActive ? null : _toggleVoice,
                      icon: Icon(
                        _listening ? Icons.mic : Icons.mic_none_rounded,
                        color: _listening ? AppColors.danger : AppColors.blue,
                      ),
                    ),
                  ],

                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.blue,
                    ),
                    onPressed: _sendingAi ? null : () => _kirim(),
                    icon: _sendingAi
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: AppColors.white,
                          ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
