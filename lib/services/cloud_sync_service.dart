import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Sinkronisasi snapshot data pribadi pengguna.
/// Firestore Android mengaktifkan cache offline secara default; operasi tulis
/// akan diantrikan SDK dan dikirim kembali saat perangkat online.
class CloudSyncService {
  CloudSyncService._();
  static final CloudSyncService instance = CloudSyncService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _busy = false;
  MapEntry<String, Map<String, dynamic>>? _pending;

  bool get isSignedIn => _auth.currentUser != null;
  String? get uid => _auth.currentUser?.uid;

  Future<void> queueSnapshot(Map<String, dynamic> snapshot) async {
    final userId = uid;
    if (userId == null) return;
    _pending = MapEntry(userId, snapshot);
    if (_busy) return;
    _busy = true;
    try {
      while (_pending != null) {
        final queued = _pending!;
        _pending = null;
        await _db.collection('users').doc(queued.key)
            .collection('private').doc('app_state')
            .set({...queued.value, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      }
    } catch (error) {
      // Data tetap ada di SharedPreferences; sinkronisasi dapat dicoba lagi
      // pada perubahan berikutnya atau saat listener menerima koneksi.
      // ignore: avoid_print
      print('Cloud sync ditunda: $error');
    } finally {
      _busy = false;
    }
  }

  Stream<Map<String, dynamic>?> watchSnapshot() {
    final userId = uid;
    if (userId == null) return const Stream.empty();
    return _db.collection('users').doc(userId).collection('private').doc('app_state')
        .snapshots().map((doc) => doc.data());
  }

  Future<void> queueGlobalSnapshot(Map<String, dynamic> snapshot) async {
    if (uid == null) return;
    try {
      await _db.collection('app_config').doc('global').set(
        {...snapshot, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true),
      );
    } catch (error) {
      // Perubahan Admin tetap tersimpan lokal dan dapat dicoba ulang.
      // ignore: avoid_print
      print('Global cloud sync ditunda: $error');
    }
  }

  Stream<Map<String, dynamic>?> watchGlobalSnapshot() =>
      _db.collection('app_config').doc('global').snapshots().map((doc) => doc.data());

  Future<Map<String, dynamic>?> downloadGlobalSnapshot() async {
    final doc = await _db.collection('app_config').doc('global').get();
    return doc.data();
  }

  Future<Map<String, dynamic>?> downloadSnapshot() async {
    final userId = uid;
    if (userId == null) return null;
    final doc = await _db.collection('users').doc(userId)
        .collection('private').doc('app_state').get();
    return doc.data();
  }
}
