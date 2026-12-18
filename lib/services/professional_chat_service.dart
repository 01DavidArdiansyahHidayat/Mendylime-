import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Chat mahasiswa-psikolog lintas perangkat.
/// Identitas peserta harus berasal dari Firebase UID.
class ProfessionalChatService {
  ProfessionalChatService._();

  static final ProfessionalChatService instance = ProfessionalChatService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String conversationId(
    String studentUid,
    String psychologistUid,
  ) {
    final ids = [studentUid, psychologistUid]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Future<void> send({
    required String studentUid,
    required String psychologistUid,
    required String senderUid,
    required String senderRole,
    required String text,
    required String studentName,
    required String studentEmail,
    required String psychologistName,
  }) async {
    final clean = text.trim();

    // Validasi pesan.
    if (clean.isEmpty || clean.length > 6000) {
      throw ArgumentError(
        'Pesan harus berisi 1-6000 karakter.',
      );
    }

    if (studentUid.isEmpty || psychologistUid.isEmpty || senderUid.isEmpty) {
      throw StateError(
        'Identitas peserta percakapan tidak lengkap.',
      );
    }

    if (studentUid == psychologistUid) {
      throw StateError(
        'Mahasiswa dan psikolog tidak boleh menggunakan UID yang sama.',
      );
    }

    // Pastikan akun yang sedang login adalah pengirim.
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      throw StateError(
        'Sesi Firebase tidak ditemukan. Silakan login kembali.',
      );
    }

    if (currentUser.uid != senderUid) {
      throw StateError(
        'UID pengirim tidak sesuai dengan akun Firebase yang login.',
      );
    }

    // Pastikan role dan UID pengirim sesuai.
    final validSender =
        (senderRole == 'mahasiswa' && senderUid == studentUid) ||
            (senderRole == 'psikolog' && senderUid == psychologistUid);

    if (!validSender) {
      throw StateError(
        'Role atau identitas pengirim tidak sesuai.',
      );
    }

    final id = conversationId(
      studentUid,
      psychologistUid,
    );

    final conversation = _db.collection('professional_chats').doc(id);

    // Ambil data percakapan terlebih dahulu.
    // Jika belum ada, buat dokumen baru.
    // Jika sudah ada, hanya perbarui lastText dan updatedAt.
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(conversation);

      if (!snapshot.exists) {
        transaction.set(conversation, {
          'participantUids': [
            studentUid,
            psychologistUid,
          ],
          'studentUid': studentUid,
          'psychologistUid': psychologistUid,
          'studentName': studentName,
          'studentEmail': studentEmail,
          'psychologistName': psychologistName,
          'lastText': clean,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final data = snapshot.data();

        if (data == null) {
          throw StateError(
            'Data percakapan tidak dapat dibaca.',
          );
        }

        final participants = List<String>.from(data['participantUids'] ?? []);

        if (data['studentUid'] != studentUid ||
            data['psychologistUid'] != psychologistUid ||
            !participants.contains(studentUid) ||
            !participants.contains(psychologistUid) ||
            participants.length != 2) {
          throw StateError(
            'Identitas peserta tidak cocok dengan percakapan yang tersimpan.',
          );
        }

        transaction.update(conversation, {
          'lastText': clean,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    // Simpan pesan setelah dokumen percakapan berhasil dibuat/diperbarui.
    await conversation.collection('messages').add({
      'senderUid': senderUid,
      'senderRole': senderRole,
      'text': clean,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Memantau pesan dalam satu percakapan.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(
    String studentUid,
    String psychologistUid,
  ) {
    return _db
        .collection('professional_chats')
        .doc(conversationId(studentUid, psychologistUid))
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  /// Memantau daftar percakapan milik psikolog.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchInbox(
    String psychologistUid,
  ) {
    return _db
        .collection('professional_chats')
        .where(
          'participantUids',
          arrayContains: psychologistUid,
        )
        .snapshots();
  }

  /// Mengambil daftar psikolog yang sudah disetujui Admin.
  Future<List<Map<String, dynamic>>> approvedPsychologists() async {
    final result = await _db
        .collection('users')
        .where('role', isEqualTo: 'psikolog')
        .where('accountStatus', isEqualTo: 'aktif')
        .get();

    return result.docs.map((doc) {
      return {
        'uid': doc.id,
        ...doc.data(),
      };
    }).toList();
  }
}
