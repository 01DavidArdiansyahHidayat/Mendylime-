# Mendylime Flutter

Aplikasi kesehatan mental mahasiswa dengan fitur mood tracking, jurnal, skrining awal (bukan diagnosis), edukasi, relaksasi, bantuan, Teman Cerita AI, dan chat profesional.

## Role akun
- **Mahasiswa**: registrasi melalui Firebase Authentication, email wajib diverifikasi.
- **Psikolog**: registrasi dengan nomor profesional dan bidang keahlian; status awal `menunggu` dan harus disetujui Admin.
- **Admin**: akun Firebase khusus dengan custom claim `admin`, dibuat operator tepercaya melalui Firebase Admin SDK.

## Setup cloud dan AI
Ikuti seluruh langkah pada `FIREBASE_OPENAI_VOICE_SETUP.md`:
- Firebase Authentication + Firestore Rules.
- Admin custom claim.
- Backend Node.js 22 + OpenAI API key di server.
- `flutter pub get` dan jalankan dengan `--dart-define=MENDYLIME_API_BASE_URL=...`.

## Menjalankan proyek
```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=MENDYLIME_API_BASE_URL=https://URL-BACKEND-KAMU
```

## Arsitektur data
- SharedPreferences: cache lokal agar data pengguna tetap tersedia pada perangkat.
- Firestore: data personal, konfigurasi konten global, dan chat profesional lintas perangkat.
- Backend Node.js: memverifikasi Firebase ID token dan menjadi perantara OpenAI Responses/Realtime. API key tidak disimpan di Flutter.
- AI offline: fallback berbasis aturan; bukan model generatif.

## Status verifikasi
Source telah diperbarui untuk integrasi Firebase Auth, Firestore sync, chat profesional cloud, AI teks OpenAI, dan AI voice Realtime WebRTC. Namun Firebase Project, `google-services.json`, Firestore Rules yang sudah dipublish, backend HTTPS, OpenAI secret, dan perangkat Android belum tersedia pada sesi pengerjaan. Flutter/Dart SDK juga tidak tersedia di lingkungan ini. Karena itu build, analyzer, test, uji dua perangkat, dan uji suara belum dapat diklaim berhasil.

Sebelum dipakai publik, lakukan pengujian pada checklist di `CHANGELOG_CLOUD_AI.md`. Snapshot data pribadi saat ini masih satu dokumen per pengguna, sehingga untuk riwayat panjang/skala besar sebaiknya dipindahkan ke dokumen per-record. Push notification FCM, penghapusan akun cloud dengan cascade, audit privasi, dan release signing masih perlu diselesaikan.

Akun Admin demo lokal `admin@mendylime.id / admin123` hanya untuk prototipe lokal ketika Firebase belum dikonfigurasi. Jangan gunakan untuk produksi.
