
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAccountService {
  FirebaseAccountService._();

  static final FirebaseAccountService instance =
      FirebaseAccountService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  // =====================================================
  // REGISTRASI AKUN
  // =====================================================

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String studyProgram,
    required String role,
    String professionalNumber = '',
    String expertise = '',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedName = name.trim();
    final normalizedRole =
        role == 'psikolog' ? 'psikolog' : 'mahasiswa';

    final credential = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw StateError(
        'Firebase tidak mengembalikan akun pengguna.',
      );
    }

    try {
      await user.updateDisplayName(normalizedName);

      // Simpan profil pengguna ke Firestore.
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': normalizedName,
        'email': normalizedEmail,
        'studyProgram': studyProgram.trim(),
        'role': normalizedRole,
        'accountStatus':
            normalizedRole == 'psikolog' ? 'menunggu' : 'aktif',
        'professionalNumber': professionalNumber.trim(),
        'expertise': expertise.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Kirim email verifikasi.
      await user.sendEmailVerification();

      // Keluar setelah registrasi berhasil.
      await _auth.signOut();
    } catch (_) {
      // Jangan menghapus akun secara otomatis.
      // Jika proses gagal, akun dapat diperiksa dan dipulihkan.
      if (_auth.currentUser != null) {
        await _auth.signOut();
      }

      rethrow;
    }
  }

  // =====================================================
  // LOGIN DENGAN VERIFIKASI EMAIL
  // =====================================================

  Future<Map<String, dynamic>> signInVerified({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    final credential = await _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw StateError('Akun Firebase tidak ditemukan.');
    }

    // Perbarui informasi akun dari Firebase Authentication.
    await user.reload();

    final refreshed = _auth.currentUser;

    if (refreshed == null) {
      throw StateError('Sesi Firebase tidak ditemukan.');
    }

    // Pastikan email sudah diverifikasi.
    if (!refreshed.emailVerified) {
      await _auth.signOut();

      throw FirebaseAuthException(
        code: 'email-not-verified',
        message:
            'Verifikasi email terlebih dahulu melalui tautan yang dikirim ke email.',
      );
    }

    // Ambil profil berdasarkan UID Firebase Authentication.
    final snapshot =
        await _db.collection('users').doc(refreshed.uid).get();

    // Periksa hak akses Admin dari custom claims.
    final tokenResult = await refreshed.getIdTokenResult(true);
    final isAdmin = tokenResult.claims?['admin'] == true;

    final firestoreData = snapshot.data();

    // Tolak profil yang mengaku Admin tanpa hak akses resmi.
    if (firestoreData?['role'] == 'admin' && !isAdmin) {
      await _auth.signOut();

      throw StateError(
        'Akun Admin tidak memiliki hak akses Admin yang sah.',
      );
    }

    // Pengguna biasa wajib memiliki profil Firestore.
    if (!snapshot.exists && !isAdmin) {
      await _auth.signOut();

      throw StateError(
        'Profil akun tidak ditemukan di Firestore.',
      );
    }

    // Pastikan data profil Firestore berupa Map.
    final profileData = firestoreData ?? <String, dynamic>{};

    // UID dan email Authentication ditulis setelah spread.
    // Dengan demikian, data Firestore tidak dapat menimpanya.
    final profile = <String, dynamic>{
      ...profileData,
      'uid': refreshed.uid,
      'email': (refreshed.email ?? normalizedEmail)
          .trim()
          .toLowerCase(),
      'name': (profileData['name'] ??
              refreshed.displayName ??
              (isAdmin ? 'Administrator' : 'Pengguna'))
          .toString(),
      if (isAdmin) 'role': 'admin',
      if (isAdmin) 'accountStatus': 'aktif',
    };

    return profile;
  }

  // =====================================================
  // MEMULIHKAN PROFIL PENGGUNA
  // =====================================================

  Future<Map<String, dynamic>?> currentProfile() async {
    final user = _auth.currentUser;

    if (user == null || !user.emailVerified) {
      return null;
    }

    final snapshot =
        await _db.collection('users').doc(user.uid).get();

    final firestoreData = snapshot.data();

    if (!snapshot.exists || firestoreData == null) {
      return null;
    }

    final claims = await user.getIdTokenResult(true);
    final isAdmin = claims.claims?['admin'] == true;

    // Akun yang mengaku Admin harus memiliki custom claim Admin.
    if (firestoreData['role'] == 'admin' && !isAdmin) {
      await _auth.signOut();
      return null;
    }

    return {
      ...firestoreData,
      'uid': user.uid,
      'email': (user.email ?? firestoreData['email'] ?? '')
          .toString()
          .trim()
          .toLowerCase(),
      if (isAdmin) 'role': 'admin',
      if (isAdmin) 'accountStatus': 'aktif',
    };
  }

  // =====================================================
  // MEMPERBARUI PASSWORD
  // =====================================================

  Future<void> updatePassword(String password) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Sesi Firebase tidak ditemukan.');
    }

    await user.updatePassword(password);
  }

  // =====================================================
  // LOGOUT
  // =====================================================

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // =====================================================
  // KIRIM ULANG EMAIL VERIFIKASI
  // =====================================================

  Future<bool> sendVerificationAgain({
    required String email,
    required String password,
  }) async {
    bool signedInHere = false;

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw StateError('Akun Firebase tidak ditemukan.');
      }

      signedInHere = true;

      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        throw StateError('Sesi Firebase tidak ditemukan.');
      }

      // Jika email sudah diverifikasi, tidak perlu mengirim ulang.
      if (refreshedUser.emailVerified) {
        return false;
      }

      await refreshedUser.sendEmailVerification();

      return true;
    } finally {
      // Akhiri sesi sementara.
      if (signedInHere && _auth.currentUser != null) {
        await _auth.signOut();
      }
    }
  }
}
