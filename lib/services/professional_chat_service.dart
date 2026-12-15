import 'package:cloud_firestore/cloud_firestore.dart';

/// Chat mahasiswa-psikolog lintas perangkat. Identitas peserta harus berasal
/// dari Firebase UID, bukan ID lokal perangkat.
class ProfessionalChatService {
  ProfessionalChatService._();
  static final ProfessionalChatService instance = ProfessionalChatService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String conversationId(String studentUid, String psychologistUid) {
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
    if (clean.isEmpty || clean.length > 6000) throw ArgumentError('Pesan harus 1-6000 karakter.');
    if (senderUid != studentUid && senderUid != psychologistUid) {
      throw StateError('Akun bukan peserta percakapan ini.');
    }
    final id = conversationId(studentUid, psychologistUid);
    final conversation = _db.collection('professional_chats').doc(id);
    await conversation.set({
      'participantUids': [studentUid, psychologistUid],
      'studentUid': studentUid,
      'psychologistUid': psychologistUid,
      'studentName': studentName,
      'studentEmail': studentEmail,
      'psychologistName': psychologistName,
      'lastText': clean,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await conversation.collection('messages').add({
      'senderUid': senderUid,
      'senderRole': senderRole,
      'text': clean,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(String studentUid, String psychologistUid) {
    return _db.collection('professional_chats').doc(conversationId(studentUid, psychologistUid))
        .collection('messages').orderBy('createdAt').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchInbox(String psychologistUid) {
    return _db.collection('professional_chats')
        .where('participantUids', arrayContains: psychologistUid).snapshots();
  }

  Future<List<Map<String, dynamic>>> approvedPsychologists() async {
    final result = await _db.collection('users')
        .where('role', isEqualTo: 'psikolog')
        .where('accountStatus', isEqualTo: 'aktif').get();
    return result.docs.map((d) => {'uid': d.id, ...d.data()}).toList();
  }
}
