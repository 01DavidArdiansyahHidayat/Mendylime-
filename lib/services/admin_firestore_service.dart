
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';

class AdminFirestoreService {
  AdminFirestoreService._();

  static final AdminFirestoreService instance =
      AdminFirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Memastikan akun yang sedang login benar-benar Admin Firebase.
  Future<void> _ensureAdmin() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Silakan login terlebih dahulu.');
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null || !refreshedUser.emailVerified) {
      throw StateError('Akun belum terverifikasi.');
    }

    final token = await refreshedUser.getIdTokenResult(true);

    if (token.claims?['admin'] != true) {
      throw StateError('Akses ditolak. Akun bukan Admin.');
    }
  }

  /// Mengubah dokumen Firestore menjadi AppUser.
  AppUser _mapUser(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return AppUser(
      id: doc.id,
      nama: (data['name'] ?? data['nama'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      programStudi:
          (data['studyProgram'] ?? data['programStudi'] ?? '').toString(),
      passwordHash: '',
      salt: '',
      role: (data['role'] ?? 'mahasiswa').toString(),
      statusAkun:
          (data['accountStatus'] ?? data['statusAkun'] ?? 'aktif').toString(),
      nomorProfesional:
          (data['professionalNumber'] ?? data['nomorProfesional'] ?? '')
              .toString(),
      bidangKeahlian:
          (data['expertise'] ?? data['bidangKeahlian'] ?? '').toString(),
    );
  }

  /// Mengambil seluruh akun mahasiswa.
  Future<List<AppUser>> loadStudents() async {
    await _ensureAdmin();

    final result = await _db
        .collection('users')
        .where('role', isEqualTo: 'mahasiswa')
        .get();

    return result.docs.map(_mapUser).toList();
  }

  /// Mengambil seluruh pengajuan dan status psikolog.
  Future<List<AppUser>> loadPsychologists() async {
    await _ensureAdmin();

    final result = await _db
        .collection('users')
        .where('role', isEqualTo: 'psikolog')
        .get();

    return result.docs.map(_mapUser).toList();
  }

  /// Memantau perubahan daftar mahasiswa secara langsung.
  Stream<List<AppUser>> watchStudents() async* {
    await _ensureAdmin();

    yield* _db
        .collection('users')
        .where('role', isEqualTo: 'mahasiswa')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_mapUser).toList());
  }

  /// Memantau perubahan pengajuan psikolog secara langsung.
  Stream<List<AppUser>> watchPsychologists() async* {
    await _ensureAdmin();

    yield* _db
        .collection('users')
        .where('role', isEqualTo: 'psikolog')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_mapUser).toList());
  }

  /// Menyetujui atau menolak pengajuan psikolog.
  Future<void> reviewPsychologist({
    required String userId,
    required bool approve,
  }) async {
    await _ensureAdmin();

    final ref = _db.collection('users').doc(userId);
    final adminUid = _auth.currentUser!.uid;

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw StateError('Akun psikolog tidak ditemukan.');
      }

      final data = snapshot.data()!;

      if (data['role'] != 'psikolog') {
        throw StateError('Akun tersebut bukan akun psikolog.');
      }

      if (data['accountStatus'] != 'menunggu') {
        throw StateError('Pengajuan ini sudah pernah diproses.');
      }

      transaction.update(ref, {
        'accountStatus': approve ? 'aktif' : 'ditolak',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminUid,
      });
    });
  }
}
