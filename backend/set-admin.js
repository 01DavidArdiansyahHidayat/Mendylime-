
import {
  applicationDefault,
  getApps,
  initializeApp,
} from 'firebase-admin/app';

import { getAuth } from 'firebase-admin/auth';

import {
  FieldValue,
  getFirestore,
} from 'firebase-admin/firestore';

const uid = '0MaTq4VZspOfeh7rzVVcrbsFogG3';

if (getApps().length === 0) {
  initializeApp({
    credential: applicationDefault(),
  });
}

const auth = getAuth();
const db = getFirestore();

async function setupAdmin() {
  try {
    const user = await auth.getUser(uid);

    if (!user.email) {
      throw new Error('Akun Admin tidak memiliki email.');
    }

    await auth.setCustomUserClaims(uid, {
      ...(user.customClaims ?? {}),
      admin: true,
    });

    await db.collection('users').doc(uid).set(
      {
        uid: user.uid,
        name: user.displayName || 'Administrator Mendylime',
        email: user.email.toLowerCase(),
        role: 'admin',
        accountStatus: 'aktif',
        studyProgram: '-',
        professionalNumber: '',
        expertise: '',
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );

    console.log('===================================');
    console.log('PENGATURAN ADMIN BERHASIL');
    console.log('Email:', user.email);
    console.log('UID:', user.uid);
    console.log('Custom Claim admin: true');
    console.log('Profil Firestore berhasil dibuat');
    console.log('Email sudah diverifikasi:', user.emailVerified);
    console.log('===================================');

    if (!user.emailVerified) {
      console.log('PERHATIAN: Email Admin belum diverifikasi.');
    }
  } catch (error) {
    console.error('GAGAL MENGATUR ADMIN:', error.message);
    process.exitCode = 1;
  }
}

await setupAdmin();
