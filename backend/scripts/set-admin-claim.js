// Jalankan hanya oleh operator tepercaya setelah Firebase Admin SDK memakai
// Application Default Credentials. Contoh: node scripts/set-admin-claim.js admin@domain.id
import admin from 'firebase-admin';
const email = process.argv[2];
if (!email) throw new Error('Gunakan: node scripts/set-admin-claim.js admin@domain.id');
admin.initializeApp();
const user = await admin.auth().getUserByEmail(email);
await admin.auth().setCustomUserClaims(user.uid, { admin: true });
await admin.firestore().collection('users').doc(user.uid).set({
  uid: user.uid, email: user.email, name: user.displayName || 'Administrator',
  role: 'admin', accountStatus: 'aktif', studyProgram: '-',
  createdAt: admin.firestore.FieldValue.serverTimestamp(),
}, { merge: true });
console.log(`Admin claim berhasil dipasang untuk ${email}. Minta pengguna login ulang.`);
process.exit(0);
