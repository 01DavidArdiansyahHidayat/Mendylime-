import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/cloud_sync_service.dart';
import '../services/firebase_account_service.dart';
import '../services/professional_chat_service.dart';
import '../services/admin_firestore_service.dart';
import 'content.dart';

/// Satu sumber data untuk seluruh aplikasi. Disimpan lokal di perangkat.
final AppStore appStore = AppStore();

/// Dipakai untuk menampilkan pesan dari lapisan data.
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

String newSalt() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
  return base64UrlEncode(bytes);
}

/// Hash SHA-256. Akun baru memakai salt; akun lama (salt kosong) tetap bisa masuk.
String hashPassword(String password, [String salt = '']) {
  final input = salt.isEmpty ? password : '$salt:$password';
  return sha256.convert(utf8.encode(input)).toString();
}

bool isEmailValid(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

String? validatePassword(String password) {
  if (password.length < 6) return 'Password minimal 6 karakter';
  return null;
}

class AppStore extends ChangeNotifier {
  static const _dataKey = 'mendylime_data_v2';
  static const _dataKeyLama = 'mendylime_data_v1';
  static const _sessionKey = 'mendylime_session_user';

  final List<AppUser> users = [];
  final List<MoodEntry> moods = [];
  final List<JournalEntry> journals = [];
  final List<ScreeningResult> screenings = [];
  final List<Article> articles = [];
  final List<AppNotification> notifications = [];
  final List<ChatMessage> chats = [];
  final List<HelpContact> helpContacts = [];
  final List<RelaxSession> relaxSessions = [];

  bool pengingatMood = true;

  String? _currentUserId;
  bool _loaded = false;
  bool _rememberSession = true;

  StreamSubscription<Map<String, dynamic>?>? _cloudSubscription;
  StreamSubscription<Map<String, dynamic>?>? _globalCloudSubscription;

  bool get loaded => _loaded;

  AppUser? get currentUser {
    final id = _currentUserId;
    if (id == null) return null;

    for (final u in users) {
      if (u.id == id) return u;
    }

    return null;
  }

  String? get _uid => currentUser?.id;

  // ---------- PENYIMPANAN ----------

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final raw = prefs.getString(_dataKey) ?? prefs.getString(_dataKeyLama);

    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;

        users.addAll(_list(data['users'], AppUser.fromJson));
        moods.addAll(_list(data['moods'], MoodEntry.fromJson));
        journals.addAll(_list(data['journals'], JournalEntry.fromJson));
        screenings.addAll(
          _list(data['screenings'], ScreeningResult.fromJson),
        );
        articles.addAll(_list(data['articles'], Article.fromJson));
        notifications.addAll(
          _list(data['notifications'], AppNotification.fromJson),
        );
        chats.addAll(_list(data['chats'], ChatMessage.fromJson));
        helpContacts.addAll(
          _list(data['helpContacts'], HelpContact.fromJson),
        );
        relaxSessions.addAll(
          _list(data['relaxSessions'], RelaxSession.fromJson),
        );

        pengingatMood = (data['pengingatMood'] as bool?) ?? true;
      } catch (_) {
        // Data rusak: aplikasi tetap dibuka dengan data kosong.
      }
    }

    _seedIfNeeded();

    final session = prefs.getString(_sessionKey);
    _currentUserId = (session == null || session.isEmpty) ? null : session;

    _loaded = true;

    await _save();
    notifyListeners();
  }

  List<T> _list<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null) return <T>[];

    return (raw as List)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _seedIfNeeded() {
    if (!users.any((u) => u.isAdmin)) {
      final salt = newSalt();

      users.add(
        AppUser(
          id: newId(),
          nama: 'Admin Mendylime',
          email: 'admin@mendylime.id',
          programStudi: '-',
          passwordHash: hashPassword('admin123', salt),
          salt: salt,
          role: 'admin',
        ),
      );
    }

    if (articles.isEmpty) {
      final now = DateTime.now();

      for (final s in seedArticles) {
        articles.add(
          Article(
            id: newId(),
            judul: s.judul,
            kategori: s.kategori,
            ringkasan: s.ringkasan,
            isi: s.isi,
            waktu: now,
          ),
        );
      }
    }

    if (helpContacts.isEmpty) {
      for (final h in defaultHelpContacts) {
        helpContacts.add(
          HelpContact(
            id: newId(),
            nama: h.nama,
            keterangan: h.keterangan,
            kontak: h.kontak,
          ),
        );
      }
    }

    if (notifications.isEmpty) {
      notifications.add(
        AppNotification(
          id: newId(),
          userId: null,
          judul: 'Selamat datang di Mendylime',
          isi: 'Mulai dengan mencatat mood harianmu.',
          waktu: DateTime.now(),
        ),
      );
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final data = {
        'users': users.map((e) => e.toJson()).toList(),
        'moods': moods.map((e) => e.toJson()).toList(),
        'journals': journals.map((e) => e.toJson()).toList(),
        'screenings': screenings.map((e) => e.toJson()).toList(),
        'articles': articles.map((e) => e.toJson()).toList(),
        'notifications': notifications.map((e) => e.toJson()).toList(),
        'chats': chats.map((e) => e.toJson()).toList(),
        'helpContacts': helpContacts.map((e) => e.toJson()).toList(),
        'relaxSessions': relaxSessions.map((e) => e.toJson()).toList(),
        'pengingatMood': pengingatMood,
      };

      await prefs.setString(_dataKey, jsonEncode(data));

      if (_currentUserId == null || !_rememberSession) {
        await prefs.remove(_sessionKey);
      } else {
        await prefs.setString(_sessionKey, _currentUserId!);
      }
    } catch (_) {
      appMessengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'Data gagal disimpan. Periksa penyimpanan perangkat lalu coba lagi.',
          ),
        ),
      );
    }
  }

  Map<String, dynamic> _cloudSnapshot() {
    final id = _uid;
    if (id == null) return <String, dynamic>{};

    return {
      'moods':
          moods.where((e) => e.userId == id).map((e) => e.toJson()).toList(),
      'journals':
          journals.where((e) => e.userId == id).map((e) => e.toJson()).toList(),
      'screenings': screenings
          .where((e) => e.userId == id)
          .map((e) => e.toJson())
          .toList(),
      'chats':
          chats.where((e) => e.userId == id).map((e) => e.toJson()).toList(),
      'notifications': notifications
          .where((e) => e.userId == id)
          .map((e) => e.toJson())
          .toList(),
      'relaxSessions': relaxSessions
          .where((e) => e.userId == id)
          .map((e) => e.toJson())
          .toList(),
      'pengingatMood': pengingatMood,
    };
  }

  // ---------- LOGIN FIREBASE DAN SINKRONISASI ----------

  Future<void> loginWithFirebaseProfile(
    Map<String, dynamic> profile, {
    bool rememberSession = true,
  }) async {
    final uid = (profile['uid'] ?? '').toString();
    final email = (profile['email'] ?? '').toString().toLowerCase();

    if (uid.isEmpty || email.isEmpty) {
      throw StateError('Profil Firebase tidak lengkap.');
    }

    // Pastikan UID profil sama dengan akun Firebase yang sedang login.
    final firebaseUser = FirebaseAccountService.instance.currentUser;

    if (firebaseUser == null) {
      throw StateError(
        'Sesi Firebase tidak ditemukan. Silakan login kembali.',
      );
    }

    if (firebaseUser.uid != uid) {
      throw StateError(
        'UID profil tidak cocok dengan akun Firebase yang sedang login.',
      );
    }

    if (!firebaseUser.emailVerified) {
      throw StateError(
        'Email belum diverifikasi. Silakan verifikasi email terlebih dahulu.',
      );
    }

    AppUser? old;

    for (final candidate in users) {
      if (candidate.email.toLowerCase() == email) {
        old = candidate;
        break;
      }
    }

    final oldId = old?.id;

    if (oldId != null && oldId != uid) {
      for (var i = 0; i < moods.length; i++) {
        if (moods[i].userId == oldId) {
          final m = moods[i];
          moods[i] = MoodEntry(
            id: m.id,
            userId: uid,
            tingkat: m.tingkat,
            catatan: m.catatan,
            faktor: m.faktor,
            waktu: m.waktu,
          );
        }
      }

      for (var i = 0; i < journals.length; i++) {
        if (journals[i].userId == oldId) {
          final j = journals[i];
          journals[i] = JournalEntry(
            id: j.id,
            userId: uid,
            judul: j.judul,
            isi: j.isi,
            kategori: j.kategori,
            waktu: j.waktu,
          );
        }
      }

      for (var i = 0; i < screenings.length; i++) {
        if (screenings[i].userId == oldId) {
          final r = screenings[i];
          screenings[i] = ScreeningResult(
            id: r.id,
            userId: uid,
            jawaban: r.jawaban,
            skor: r.skor,
            level: r.level,
            darurat: r.darurat,
            waktu: r.waktu,
          );
        }
      }

      for (var i = 0; i < relaxSessions.length; i++) {
        if (relaxSessions[i].userId == oldId) {
          final r = relaxSessions[i];
          relaxSessions[i] = RelaxSession(
            id: r.id,
            userId: uid,
            waktu: r.waktu,
          );
        }
      }

      for (var i = 0; i < notifications.length; i++) {
        final n = notifications[i];

        if (n.userId == oldId || n.dibacaOleh.contains(oldId)) {
          final readers = n.dibacaOleh
              .map((reader) => reader == oldId ? uid : reader)
              .toList();

          notifications[i] = AppNotification(
            id: n.id,
            userId: n.userId == oldId ? uid : n.userId,
            judul: n.judul,
            isi: n.isi,
            waktu: n.waktu,
            dibacaOleh: readers,
          );
        }
      }

      for (var i = 0; i < chats.length; i++) {
        final c = chats[i];

        final migratedUserId = c.userId == oldId ? uid : c.userId;
        final migratedPsychologistId =
            c.psikologId == oldId ? uid : c.psikologId;

        if (migratedUserId != c.userId ||
            migratedPsychologistId != c.psikologId) {
          chats[i] = ChatMessage(
            id: c.id,
            userId: migratedUserId,
            jenis: c.jenis,
            pengirim: c.pengirim,
            teks: c.teks,
            waktu: c.waktu,
            psikologId: migratedPsychologistId,
          );
        }
      }

      users.removeWhere((u) => u.id == oldId);
    }

    users.removeWhere(
      (u) => u.id == uid || u.email.toLowerCase() == email,
    );

    users.add(
      AppUser(
        id: uid,
        nama: (profile['name'] ?? '').toString(),
        email: email,
        programStudi: (profile['studyProgram'] ?? '').toString(),
        passwordHash: '',
        salt: '',
        role: (profile['role'] ?? 'mahasiswa').toString(),
        statusAkun: (profile['accountStatus'] ?? 'aktif').toString(),
        nomorProfesional: (profile['professionalNumber'] ?? '').toString(),
        bidangKeahlian: (profile['expertise'] ?? '').toString(),
      ),
    );

    _currentUserId = uid;
    _rememberSession = rememberSession;

    Map<String, dynamic>? remote;

    try {
      remote = await CloudSyncService.instance.downloadSnapshot();
    } catch (e) {
      debugPrint('Cloud data offline, memakai cache lokal: $e');
    }

    if (remote != null) {
      _applyCloudSnapshot(remote, uid);
    } else {
      unawaited(
        CloudSyncService.instance.queueSnapshot(_cloudSnapshot()),
      );
    }

    Map<String, dynamic>? globalRemote;

    try {
      globalRemote = await CloudSyncService.instance.downloadGlobalSnapshot();
    } catch (e) {
      debugPrint('Konfigurasi global belum tersedia offline: $e');
    }

    if (globalRemote != null) {
      _applyGlobalCloudSnapshot(globalRemote);
    } else if ((profile['role'] ?? '') == 'admin') {
      unawaited(
        CloudSyncService.instance.queueGlobalSnapshot(
          _globalCloudSnapshot(),
        ),
      );
    }

    await _cloudSubscription?.cancel();
    await _globalCloudSubscription?.cancel();

    _globalCloudSubscription =
        CloudSyncService.instance.watchGlobalSnapshot().listen((snapshot) {
      if (snapshot == null || _currentUserId != uid) return;

      _applyGlobalCloudSnapshot(snapshot);
      unawaited(_save());
      notifyListeners();
    });

    _cloudSubscription =
        CloudSyncService.instance.watchSnapshot().listen((snapshot) {
      if (snapshot == null || _currentUserId != uid) return;

      _applyCloudSnapshot(snapshot, uid);
      unawaited(_save());
      notifyListeners();
    });

    if ((profile['role'] ?? '') == 'mahasiswa') {
      await loadApprovedPsychologists();
    }

    if ((profile['role'] ?? '') == 'admin') {
      await loadAdminDirectory();
    }

    await _save();
    notifyListeners();
  }

  Map<String, dynamic> _globalCloudSnapshot() => {
        'articles': articles.map((e) => e.toJson()).toList(),
        'helpContacts': helpContacts.map((e) => e.toJson()).toList(),
        'globalNotifications': notifications
            .where((e) => e.userId == null)
            .map((e) => e.toJson())
            .toList(),
      };

  void _applyGlobalCloudSnapshot(Map<String, dynamic> data) {
    if (data['articles'] is List) {
      articles
        ..clear()
        ..addAll(_list(data['articles'], Article.fromJson));
    }

    if (data['helpContacts'] is List) {
      helpContacts
        ..clear()
        ..addAll(_list(data['helpContacts'], HelpContact.fromJson));
    }

    if (data['globalNotifications'] is List) {
      notifications.removeWhere((e) => e.userId == null);

      notifications.addAll(
        _list(data['globalNotifications'], AppNotification.fromJson),
      );
    }
  }

  void _applyCloudSnapshot(Map<String, dynamic> data, String uid) {
    T parse<T>(
      dynamic value,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      final map = Map<String, dynamic>.from(value as Map);
      return fromJson(map);
    }

    void replace<T>(
      List<T> target,
      dynamic raw,
      T Function(Map<String, dynamic>) fromJson,
      String Function(T) owner,
    ) {
      target.removeWhere((e) => owner(e) == uid);

      if (raw is List) {
        target.addAll(raw.map((e) => parse(e, fromJson)));
      }
    }

    replace(moods, data['moods'], MoodEntry.fromJson, (e) => e.userId);
    replace(journals, data['journals'], JournalEntry.fromJson, (e) => e.userId);
    replace(
      screenings,
      data['screenings'],
      ScreeningResult.fromJson,
      (e) => e.userId,
    );
    replace(chats, data['chats'], ChatMessage.fromJson, (e) => e.userId);
    replace(
      notifications,
      data['notifications'],
      AppNotification.fromJson,
      (e) => e.userId ?? '',
    );
    replace(
      relaxSessions,
      data['relaxSessions'],
      RelaxSession.fromJson,
      (e) => e.userId,
    );

    pengingatMood = (data['pengingatMood'] as bool?) ?? pengingatMood;
  }

  // ---------- DIREKTORI ADMIN FIREBASE ----------

  /// Mengambil daftar mahasiswa dan psikolog langsung dari Firestore.
  /// Admin tidak membaca data pribadi mood, jurnal, maupun skrining.
  Future<void> loadAdminDirectory() async {
    if (!CloudSyncService.instance.isSignedIn) return;

    try {
      final service = AdminFirestoreService.instance;

      final results = await Future.wait([
        service.loadStudents(),
        service.loadPsychologists(),
      ]);

      final firebaseAdminUid = FirebaseAccountService.instance.currentUser?.uid;

      users.removeWhere(
        (u) => u.role == 'mahasiswa' || u.isPsychologist,
      );

      users.addAll(results.expand((list) => list));

      if (firebaseAdminUid != null &&
          !users.any((u) => u.id == firebaseAdminUid)) {
        final profile = await FirebaseAccountService.instance.currentProfile();

        if (profile != null) {
          users.add(
            AppUser(
              id: firebaseAdminUid,
              nama: (profile['name'] ?? 'Administrator').toString(),
              email: (profile['email'] ?? '').toString(),
              programStudi: (profile['studyProgram'] ?? '-').toString(),
              passwordHash: '',
              salt: '',
              role: 'admin',
              statusAkun: 'aktif',
              nomorProfesional: '',
              bidangKeahlian: '',
            ),
          );
        }
      }

      await _save();
      notifyListeners();
    } catch (e) {
      debugPrint('Direktori Admin gagal dimuat: $e');
      rethrow;
    }
  }

  // ---------- PSIKOLOG AKTIF UNTUK MAHASISWA ----------

  Future<void> loadApprovedPsychologists() async {
    if (!CloudSyncService.instance.isSignedIn) return;

    try {
      final profiles =
          await ProfessionalChatService.instance.approvedPsychologists();

      // Bersihkan daftar psikolog lama sebelum memasukkan hasil terbaru.
      // Ini mencegah psikolog yang sudah tidak aktif tertinggal di memori.
      users.removeWhere((u) => u.isPsychologist);

      for (final p in profiles) {
        final id = (p['uid'] ?? '').toString();

        if (id.isEmpty) continue;

        users.add(
          AppUser(
            id: id,
            nama: (p['name'] ?? 'Psikolog').toString(),
            email: (p['email'] ?? '').toString(),
            programStudi: (p['studyProgram'] ?? '').toString(),
            passwordHash: '',
            salt: '',
            role: 'psikolog',
            statusAkun: 'aktif',
            nomorProfesional: (p['professionalNumber'] ?? '').toString(),
            bidangKeahlian: (p['expertise'] ?? '').toString(),
          ),
        );
      }

      await _save();
      notifyListeners();
    } catch (e) {
      debugPrint('Direktori psikolog belum dapat dimuat: $e');
    }
  }

  // ---------- CHAT PROFESIONAL DARI FIRESTORE ----------

  void mergeCloudProfessionalMessages(
    String studentUid,
    String psychologistUid,
    List<Map<String, dynamic>> remote,
  ) {
    chats.removeWhere(
      (m) =>
          m.jenis == 'profesional' &&
          m.userId == studentUid &&
          m.psikologId == psychologistUid,
    );

    for (final item in remote) {
      final created = item['createdAt'];

      final time = created is Timestamp
          ? created.toDate()
          : (created is DateTime ? created : DateTime.now());

      chats.add(
        ChatMessage(
          id: (item['id'] ?? newId()).toString(),
          userId: studentUid,
          jenis: 'profesional',
          psikologId: psychologistUid,
          pengirim: item['senderRole'] == 'psikolog' ? 'psikolog' : 'user',
          teks: (item['text'] ?? '').toString(),
          waktu: time,
        ),
      );
    }

    chats.sort((a, b) => a.waktu.compareTo(b.waktu));
    notifyListeners();
  }

  void mergeCloudStudentContact(Map<String, dynamic> data) {
    final id = (data['studentUid'] ?? '').toString();
    if (id.isEmpty) return;

    if (!users.any((u) => u.id == id)) {
      users.add(
        AppUser(
          id: id,
          nama: (data['studentName'] ?? 'Mahasiswa').toString(),
          email: (data['studentEmail'] ?? '').toString(),
          programStudi: '',
          passwordHash: '',
          role: 'mahasiswa',
        ),
      );
    }

    final psychologistId = (data['psychologistUid'] ?? '').toString();

    final previewId = 'cloud-preview-$id-$psychologistId';

    chats.removeWhere((m) => m.id == previewId);

    final lastText = (data['lastText'] ?? '').toString();

    if (lastText.isNotEmpty &&
        psychologistId.isNotEmpty &&
        !chats.any(
          (m) =>
              m.userId == id &&
              m.psikologId == psychologistId &&
              m.jenis == 'profesional',
        )) {
      final rawTime = data['updatedAt'];
      final time = rawTime is Timestamp ? rawTime.toDate() : DateTime.now();

      chats.add(
        ChatMessage(
          id: previewId,
          userId: id,
          jenis: 'profesional',
          psikologId: psychologistId,
          pengirim: 'user',
          teks: lastText,
          waktu: time,
        ),
      );
    }

    notifyListeners();
  }

  // ---------- PERUBAHAN DAN SINKRONISASI ----------

  void _changed() {
    unawaited(_save());

    if (Firebase.apps.isNotEmpty && CloudSyncService.instance.isSignedIn) {
      unawaited(
        CloudSyncService.instance.queueSnapshot(_cloudSnapshot()),
      );

      if (currentUser?.isAdmin == true) {
        unawaited(
          CloudSyncService.instance.queueGlobalSnapshot(
            _globalCloudSnapshot(),
          ),
        );
      }
    }

    notifyListeners();
  }

  // ---------- AKUN ----------

  String? register({
    required String nama,
    required String email,
    required String password,
    required String programStudi,
    String role = 'mahasiswa',
    String nomorProfesional = '',
    String bidangKeahlian = '',
  }) {
    final namaBersih = nama.trim();
    final emailBersih = email.trim().toLowerCase();
    final prodiBersih = programStudi.trim();

    if (namaBersih.isEmpty) return 'Nama wajib diisi';

    if (!isEmailValid(emailBersih)) {
      return 'Format email tidak valid';
    }

    if (prodiBersih.isEmpty) {
      return 'Program studi atau institusi wajib diisi';
    }

    if (role != 'mahasiswa' && role != 'psikolog') {
      return 'Role pendaftaran tidak valid';
    }

    if (role == 'psikolog' && nomorProfesional.trim().isEmpty) {
      return 'Nomor registrasi profesional wajib diisi';
    }

    if (role == 'psikolog' && bidangKeahlian.trim().isEmpty) {
      return 'Bidang keahlian wajib diisi';
    }

    final errPassword = validatePassword(password);
    if (errPassword != null) return errPassword;

    if (users.any((u) => u.email == emailBersih)) {
      return 'Email sudah terdaftar';
    }

    final salt = newSalt();

    final user = AppUser(
      id: newId(),
      nama: namaBersih,
      email: emailBersih,
      programStudi: prodiBersih,
      passwordHash: hashPassword(password, salt),
      salt: salt,
      role: role,
      statusAkun: role == 'psikolog' ? 'menunggu' : 'aktif',
      nomorProfesional: nomorProfesional.trim(),
      bidangKeahlian: bidangKeahlian.trim(),
    );

    users.add(user);

    notifications.add(
      AppNotification(
        id: newId(),
        userId: user.id,
        judul: 'Selamat datang, $namaBersih',
        isi: 'Akunmu sudah dibuat. Mulai dengan mencatat mood harianmu.',
        waktu: DateTime.now(),
      ),
    );

    _changed();
    return null;
  }

  String? login(
    String email,
    String password, {
    bool rememberSession = true,
  }) {
    final emailBersih = email.trim().toLowerCase();

    AppUser? user;

    for (final u in users) {
      if (u.email.trim().toLowerCase() == emailBersih) {
        user = u;
        break;
      }
    }

    if (user == null) {
      final sandiCocok = users.any(
        (u) => u.passwordHash == hashPassword(password, u.salt),
      );

      return sandiCocok ? 'EMAIL_SALAH' : 'EMAIL_DAN_PASSWORD_SALAH';
    }

    final passwordBenar =
        user.passwordHash == hashPassword(password, user.salt);

    if (!passwordBenar) {
      return 'PASSWORD_SALAH';
    }

    if (user.isPsychologist && user.statusAkun != 'aktif') {
      return user.statusAkun == 'menunggu'
          ? 'Akun Psikolog masih menunggu verifikasi Admin'
          : 'Pengajuan akun Psikolog ditolak. Hubungi Admin';
    }

    _currentUserId = user.id;
    _rememberSession = rememberSession;

    _changed();
    return null;
  }

  void logout() {
    _currentUserId = null;

    unawaited(_cloudSubscription?.cancel());
    unawaited(_globalCloudSubscription?.cancel());

    _cloudSubscription = null;
    _globalCloudSubscription = null;

    if (Firebase.apps.isNotEmpty) {
      unawaited(FirebaseAccountService.instance.signOut());
    }

    _changed();
  }

  String? resetPasswordByEmail({
    required String email,
    required String passwordBaru,
  }) {
    final e = email.trim().toLowerCase();

    final idx = users.indexWhere(
      (u) => u.email == e && !u.isAdmin,
    );

    if (idx < 0) return 'Email tidak ditemukan';

    final err = validatePassword(passwordBaru);
    if (err != null) return err;

    final user = users[idx];
    final salt = newSalt();

    users[idx] = user.copyWith(
      passwordHash: hashPassword(passwordBaru, salt),
      salt: salt,
    );

    _changed();
    return null;
  }

  String? updateProfile({
    required String nama,
    required String programStudi,
    String? passwordBaru,
  }) {
    final user = currentUser;

    if (user == null) return 'Kamu belum masuk';
    if (nama.trim().isEmpty) return 'Nama wajib diisi';

    if (programStudi.trim().isEmpty) {
      return 'Program studi wajib diisi';
    }

    var salt = user.salt;
    var hash = user.passwordHash;

    if (passwordBaru != null && passwordBaru.isNotEmpty) {
      final err = validatePassword(passwordBaru);
      if (err != null) return err;

      salt = newSalt();
      hash = hashPassword(passwordBaru, salt);
    }

    final idx = users.indexWhere((u) => u.id == user.id);

    users[idx] = AppUser(
      id: user.id,
      nama: nama.trim(),
      email: user.email,
      programStudi: programStudi.trim(),
      passwordHash: hash,
      salt: salt,
      role: user.role,
      statusAkun: user.statusAkun,
      nomorProfesional: user.nomorProfesional,
      bidangKeahlian: user.bidangKeahlian,
    );

    if (Firebase.apps.isNotEmpty && CloudSyncService.instance.isSignedIn) {
      unawaited(
        FirebaseFirestore.instance.collection('users').doc(user.id).update({
          'name': nama.trim(),
          'studyProgram': programStudi.trim(),
        }).catchError((e) {
          debugPrint('Profil cloud gagal diperbarui: $e');
        }),
      );
    }

    _changed();
    return null;
  }

  Future<String?> updateFirebasePassword(String password) async {
    final validation = validatePassword(password);
    if (validation != null) return validation;

    try {
      if (Firebase.apps.isNotEmpty && CloudSyncService.instance.isSignedIn) {
        await FirebaseAccountService.instance.updatePassword(password);
      } else {
        final user = currentUser;
        if (user == null) return 'Kamu belum masuk';

        final salt = newSalt();
        final index = users.indexWhere((u) => u.id == user.id);

        users[index] = user.copyWith(
          passwordHash: hashPassword(password, salt),
          salt: salt,
        );

        _changed();
      }

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  // ---------- PENGELOLAAN DATA PRIBADI ----------

  void hapusDataPribadi() {
    final id = _uid;
    if (id == null) return;

    _removeUserData(id);
    _changed();
  }

  void hapusAkun() {
    final id = _uid;
    if (id == null) return;

    _removeUserData(id);
    users.removeWhere((u) => u.id == id);
    _currentUserId = null;

    _changed();
  }

  void _removeUserData(String id) {
    moods.removeWhere((e) => e.userId == id);
    journals.removeWhere((e) => e.userId == id);
    screenings.removeWhere((e) => e.userId == id);
    chats.removeWhere((e) => e.userId == id);

    for (final n in notifications) {
      n.dibacaOleh.remove(id);
    }

    notifications.removeWhere((e) => e.userId == id);
    relaxSessions.removeWhere((e) => e.userId == id);
  }

  // ---------- MOOD ----------

  String? addMood({
    required int tingkat,
    required String catatan,
    List<String> faktor = const [],
  }) {
    final id = _uid;

    if (id == null) return 'Kamu belum masuk';

    if (tingkat < 1 || tingkat > 5) {
      return 'Pilih mood terlebih dahulu';
    }

    if (catatan.length > 500) {
      return 'Catatan maksimal 500 karakter';
    }

    moods.add(
      MoodEntry(
        id: newId(),
        userId: id,
        tingkat: tingkat,
        catatan: catatan.trim(),
        faktor: List<String>.from(faktor),
        waktu: DateTime.now(),
      ),
    );

    _changed();
    return null;
  }

  String? updateMood({
    required String moodId,
    required int tingkat,
    required String catatan,
    required List<String> faktor,
  }) {
    final id = _uid;

    if (id == null) return 'Kamu belum masuk';

    if (tingkat < 1 || tingkat > 5) {
      return 'Pilih mood terlebih dahulu';
    }

    if (catatan.length > 500) {
      return 'Catatan maksimal 500 karakter';
    }

    final index = moods.indexWhere(
      (m) => m.id == moodId && m.userId == id,
    );

    if (index == -1) {
      return 'Catatan mood tidak ditemukan';
    }

    final moodLama = moods[index];

    moods[index] = MoodEntry(
      id: moodLama.id,
      userId: moodLama.userId,
      tingkat: tingkat,
      catatan: catatan.trim(),
      faktor: List<String>.from(faktor),
      waktu: moodLama.waktu,
    );

    _changed();
    return null;
  }

  String? deleteMood(String moodId) {
    final id = _uid;

    if (id == null) return 'Kamu belum masuk';

    final index = moods.indexWhere(
      (m) => m.id == moodId && m.userId == id,
    );

    if (index == -1) {
      return 'Catatan mood tidak ditemukan';
    }

    moods.removeAt(index);
    _changed();
    return null;
  }

  List<MoodEntry> get myMoods {
    final id = _uid;
    final list = moods.where((m) => m.userId == id).toList();

    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  bool get sudahMoodHariIni {
    final now = DateTime.now();
    return myMoods.any((m) => sameDay(m.waktu, now));
  }

  List<double?> get moodMingguIni {
    final id = _uid;
    final now = DateTime.now();
    final hasil = <double?>[];

    for (var i = 6; i >= 0; i--) {
      final hari = now.subtract(Duration(days: i));

      final nilai = moods
          .where((m) => m.userId == id && sameDay(m.waktu, hari))
          .map((m) => m.tingkat.toDouble())
          .toList();

      hasil.add(
        nilai.isEmpty ? null : nilai.reduce((a, b) => a + b) / nilai.length,
      );
    }

    return hasil;
  }

  int get streakMood {
    final hariCatat = myMoods
        .map(
          (m) => DateTime(
            m.waktu.year,
            m.waktu.month,
            m.waktu.day,
          ),
        )
        .toSet();

    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);

    if (!hariCatat.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var n = 0;

    while (hariCatat.contains(cursor)) {
      n++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return n;
  }

  // ---------- JURNAL ----------

  String? addJournal({
    required String judul,
    required String isi,
    String kategori = 'Refleksi Diri',
  }) {
    final id = _uid;

    if (id == null) return 'Kamu belum masuk';
    if (isi.trim().isEmpty) return 'Isi jurnal tidak boleh kosong';

    final judulBersih = judul.trim().isEmpty ? 'Tanpa judul' : judul.trim();

    journals.add(
      JournalEntry(
        id: newId(),
        userId: id,
        judul: judulBersih,
        isi: isi.trim(),
        kategori: kategori,
        waktu: DateTime.now(),
      ),
    );

    _changed();
    return null;
  }

  void deleteJournal(String entryId) {
    final id = _uid;

    journals.removeWhere(
      (e) => e.id == entryId && e.userId == id,
    );

    _changed();
  }

  List<JournalEntry> get myJournals {
    final id = _uid;
    final list = journals.where((e) => e.userId == id).toList();

    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  // ---------- SKRINING ----------

  ScreeningResult? addScreening(List<int> jawaban) {
    final id = _uid;
    if (id == null) return null;

    final outcome = hitungSkrining(jawaban);

    final hasil = ScreeningResult(
      id: newId(),
      userId: id,
      jawaban: List<int>.from(jawaban),
      skor: outcome.skor,
      level: outcome.level,
      darurat: outcome.darurat,
      waktu: DateTime.now(),
    );

    screenings.add(hasil);

    notifications.add(
      AppNotification(
        id: newId(),
        userId: id,
        judul: 'Hasil skrining awal tersedia',
        isi: 'Buka menu Skrining untuk melihat hasilmu.',
        waktu: DateTime.now(),
      ),
    );

    _changed();
    return hasil;
  }

  List<ScreeningResult> get mySkrining {
    final id = _uid;
    final list = screenings.where((e) => e.userId == id).toList();

    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  // ---------- EDUKASI ----------

  List<Article> get allArticles {
    final list = List<Article>.from(articles);

    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  // ---------- BANTUAN ----------

  List<HelpContact> get allHelp => List<HelpContact>.from(helpContacts);

  // ---------- NOTIFIKASI ----------

  List<AppNotification> get myNotifications {
    final id = _uid;

    final list =
        notifications.where((n) => n.userId == null || n.userId == id).toList();

    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  int get unreadCount {
    final id = _uid;

    return myNotifications.where((n) => !n.dibacaOleh.contains(id)).length;
  }

  void markRead(String notifId) {
    final id = _uid;
    if (id == null) return;

    for (final n in notifications) {
      if (n.id == notifId && !n.dibacaOleh.contains(id)) {
        n.dibacaOleh.add(id);
      }
    }

    _changed();
  }

  void markAllRead() {
    final id = _uid;
    if (id == null) return;

    for (final n in myNotifications) {
      if (!n.dibacaOleh.contains(id)) {
        n.dibacaOleh.add(id);
      }
    }

    _changed();
  }

  // ---------- CHAT ----------

  List<AppUser> get psikologAktif =>
      users.where((u) => u.isPsychologist && u.isApproved).toList()
        ..sort((a, b) => a.nama.compareTo(b.nama));

  List<ChatMessage> chatOf(String jenis) {
    final id = _uid;

    final list =
        chats.where((e) => e.userId == id && e.jenis == jenis).toList();

    list.sort((a, b) => a.waktu.compareTo(b.waktu));
    return list;
  }

  List<ChatMessage> chatProfesionalMahasiswa(
    String mahasiswaId,
    String psikologId,
  ) {
    final list = chats
        .where(
          (e) =>
              e.jenis == 'profesional' &&
              e.userId == mahasiswaId &&
              e.psikologId == psikologId,
        )
        .toList();

    list.sort((a, b) => a.waktu.compareTo(b.waktu));
    return list;
  }

  List<AppUser> mahasiswaDenganChatUntukPsikolog(
    String psikologId,
  ) {
    final ids = chats
        .where(
          (e) => e.jenis == 'profesional' && e.psikologId == psikologId,
        )
        .map((e) => e.userId)
        .toSet();

    final list = users
        .where(
          (u) => ids.contains(u.id) && u.role == 'mahasiswa',
        )
        .toList();

    list.sort((a, b) => a.nama.compareTo(b.nama));
    return list;
  }

  int pesanBelumDibalas(
    String psikologId,
    String mahasiswaId,
  ) =>
      chats
          .where(
            (e) =>
                e.jenis == 'profesional' &&
                e.psikologId == psikologId &&
                e.userId == mahasiswaId &&
                e.pengirim == 'user',
          )
          .length -
      chats
          .where(
            (e) =>
                e.jenis == 'profesional' &&
                e.psikologId == psikologId &&
                e.userId == mahasiswaId &&
                e.pengirim == 'psikolog',
          )
          .length;

  void addChat({
    required String jenis,
    required String pengirim,
    required String teks,
  }) {
    final id = _uid;
    if (id == null) return;

    chats.add(
      ChatMessage(
        id: newId(),
        userId: id,
        jenis: jenis,
        pengirim: pengirim,
        teks: teks,
        waktu: DateTime.now(),
      ),
    );

    _changed();
  }

  void addChatProfesional({
    required String mahasiswaId,
    required String psikologId,
    required String pengirim,
    required String teks,
  }) {
    if (currentUser == null || teks.trim().isEmpty) return;

    if (pengirim == 'user' && currentUser!.id != mahasiswaId) {
      return;
    }

    if (pengirim == 'psikolog' && currentUser!.id != psikologId) {
      return;
    }

    chats.add(
      ChatMessage(
        id: newId(),
        userId: mahasiswaId,
        jenis: 'profesional',
        psikologId: psikologId,
        pengirim: pengirim,
        teks: teks.trim(),
        waktu: DateTime.now(),
      ),
    );

    _changed();
  }

  // ---------- RELAKSASI DAN PENGATURAN ----------

  void catatRelaksasi() {
    final id = _uid;
    if (id == null) return;

    relaxSessions.add(
      RelaxSession(
        id: newId(),
        userId: id,
        waktu: DateTime.now(),
      ),
    );

    _changed();
  }

  int get sesiRelaksasiBulanIni {
    final id = _uid;
    final now = DateTime.now();

    return relaxSessions
        .where(
          (r) =>
              r.userId == id &&
              r.waktu.year == now.year &&
              r.waktu.month == now.month,
        )
        .length;
  }

  int get moodBulanIni {
    final now = DateTime.now();

    return myMoods
        .where(
          (m) => m.waktu.year == now.year && m.waktu.month == now.month,
        )
        .length;
  }

  int get hariJurnalBulanIni {
    final now = DateTime.now();
    final hari = <DateTime>{};

    for (final j in myJournals) {
      if (j.waktu.year == now.year && j.waktu.month == now.month) {
        hari.add(
          DateTime(
            j.waktu.year,
            j.waktu.month,
            j.waktu.day,
          ),
        );
      }
    }

    return hari.length;
  }

  void setPengingatMood(bool nilai) {
    pengingatMood = nilai;
    _changed();
  }

  // ---------- ADMIN ----------

  bool get isAdminSignedIn => currentUser?.isAdmin ?? false;

  List<AppUser> get students {
    final list = users.where((u) => u.role == 'mahasiswa').toList();

    list.sort((a, b) => a.nama.compareTo(b.nama));
    return list;
  }

  List<AppUser> get psychologistApplications =>
      users.where((u) => u.isPsychologist).toList()
        ..sort((a, b) => a.nama.compareTo(b.nama));

  /// Verifikasi psikolog dilakukan langsung melalui Firestore.
  /// Perubahan lokal hanya dilakukan setelah Firestore berhasil.
  Future<String?> reviewPsychologist(
    String userId, {
    required bool approve,
  }) async {
    if (!isAdminSignedIn) {
      return 'Hanya Admin yang dapat memverifikasi akun Psikolog.';
    }

    final idx = users.indexWhere(
      (u) => u.id == userId && u.isPsychologist,
    );

    if (idx < 0) {
      return 'Pengajuan Psikolog tidak ditemukan.';
    }

    try {
      await AdminFirestoreService.instance.reviewPsychologist(
        userId: userId,
        approve: approve,
      );

      users[idx] = users[idx].copyWith(
        statusAkun: approve ? 'aktif' : 'ditolak',
      );

      await _save();
      notifyListeners();

      return null;
    } catch (e) {
      debugPrint('Verifikasi psikolog gagal: $e');

      return 'Gagal memperbarui status psikolog: '
          '${e.toString().replaceFirst('Exception: ', '')}';
    }
  }

  // Catatan: jumlah berikut masih menghitung data yang tersedia
  // di perangkat Admin, belum merupakan agregasi seluruh pengguna.
  int get jumlahMood => moods.length;
  int get jumlahJurnal => journals.length;
  int get jumlahSkrining => screenings.length;

  int get skriningTinggi => screenings.where((s) => s.level == 'Tinggi').length;

  // ---------- ARTIKEL ADMIN ----------

  String? addArticle({
    required String judul,
    required String kategori,
    required String ringkasan,
    required String isi,
  }) {
    if (!isAdminSignedIn) {
      return 'Hanya admin yang dapat menambah artikel';
    }

    if (judul.trim().isEmpty) return 'Judul wajib diisi';
    if (isi.trim().isEmpty) return 'Isi artikel wajib diisi';

    articles.add(
      Article(
        id: newId(),
        judul: judul.trim(),
        kategori: kategori,
        ringkasan: ringkasan.trim(),
        isi: isi.trim(),
        waktu: DateTime.now(),
      ),
    );

    notifications.add(
      AppNotification(
        id: newId(),
        userId: null,
        judul: 'Artikel baru',
        isi: judul.trim(),
        waktu: DateTime.now(),
      ),
    );

    _changed();
    return null;
  }

  String? updateArticle({
    required String id,
    required String judul,
    required String kategori,
    required String ringkasan,
    required String isi,
  }) {
    if (!isAdminSignedIn) {
      return 'Hanya admin yang dapat mengubah artikel';
    }

    if (judul.trim().isEmpty) return 'Judul wajib diisi';
    if (isi.trim().isEmpty) return 'Isi artikel wajib diisi';

    final idx = articles.indexWhere((a) => a.id == id);
    if (idx < 0) return 'Artikel tidak ditemukan';

    articles[idx] = articles[idx].copyWith(
      judul: judul.trim(),
      kategori: kategori,
      ringkasan: ringkasan.trim(),
      isi: isi.trim(),
    );

    _changed();
    return null;
  }

  void deleteArticle(String id) {
    if (!isAdminSignedIn) return;

    articles.removeWhere((a) => a.id == id);
    _changed();
  }

  // ---------- KONTAK BANTUAN ADMIN ----------

  String? addHelp({
    required String nama,
    required String keterangan,
    required String kontak,
  }) {
    if (!isAdminSignedIn) {
      return 'Hanya admin yang dapat mengubah informasi bantuan';
    }

    if (nama.trim().isEmpty || kontak.trim().isEmpty) {
      return 'Nama dan kontak wajib diisi';
    }

    helpContacts.add(
      HelpContact(
        id: newId(),
        nama: nama.trim(),
        keterangan: keterangan.trim(),
        kontak: kontak.trim(),
      ),
    );

    _changed();
    return null;
  }

  String? updateHelp({
    required String id,
    required String nama,
    required String keterangan,
    required String kontak,
  }) {
    if (!isAdminSignedIn) {
      return 'Hanya admin yang dapat mengubah informasi bantuan';
    }

    if (nama.trim().isEmpty || kontak.trim().isEmpty) {
      return 'Nama dan kontak wajib diisi';
    }

    final idx = helpContacts.indexWhere((h) => h.id == id);
    if (idx < 0) return 'Data tidak ditemukan';

    helpContacts[idx] = helpContacts[idx].copyWith(
      nama: nama.trim(),
      keterangan: keterangan.trim(),
      kontak: kontak.trim(),
    );

    _changed();
    return null;
  }

  void deleteHelp(String id) {
    if (!isAdminSignedIn) return;

    helpContacts.removeWhere((h) => h.id == id);
    _changed();
  }

  // ---------- NOTIFIKASI SIARAN ADMIN ----------

  String? sendBroadcast({
    required String judul,
    required String isi,
  }) {
    if (!isAdminSignedIn) {
      return 'Hanya admin yang dapat mengirim notifikasi';
    }

    if (judul.trim().isEmpty) return 'Judul wajib diisi';
    if (isi.trim().isEmpty) return 'Isi notifikasi wajib diisi';

    notifications.add(
      AppNotification(
        id: newId(),
        userId: null,
        judul: judul.trim(),
        isi: isi.trim(),
        waktu: DateTime.now(),
      ),
    );

    _changed();
    return null;
  }

  // ---------- HAPUS MAHASISWA DARI DAFTAR LOKAL ----------

  void deleteStudent(String userId) {
    if (!isAdminSignedIn) return;

    _removeUserData(userId);
    users.removeWhere((u) => u.id == userId && !u.isAdmin);

    _changed();
  }
}
