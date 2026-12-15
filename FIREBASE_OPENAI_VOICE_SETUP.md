# Panduan aktivasi Mendylime: Firebase + AI OpenAI + suara Realtime

Dokumen ini menjelaskan konfigurasi yang harus dilakukan pemilik proyek. ZIP tidak menyertakan kredensial Firebase maupun OpenAI.

## 1. Firebase Android

1. Buat proyek di Firebase Console.
2. Tambahkan Android app dengan package/application ID **`com.example.mendlyme`** (ikuti `android/app/build.gradle.kts`).
3. Unduh `google-services.json` dan letakkan di `android/app/google-services.json`.
4. Firebase Console > Authentication > Sign-in method: aktifkan **Email/Password**.
5. Authentication > Templates: atur template verifikasi email dan reset password.
6. Buat Cloud Firestore database.
7. Dari root proyek, pasang Firebase CLI dan login, lalu jalankan `firebase deploy --only firestore:rules`.
8. Periksa bahwa Rules yang aktif sama dengan file `firestore.rules`.

Android memakai Firebase native config. Jika nanti mengaktifkan iOS/Web, konfigurasi platform masing-masing belum disertakan.

## 2. Membuat akun Admin yang aman

Akun Admin demo lokal `admin@mendylime.id / admin123` hanya untuk prototipe lokal dan tidak digunakan sebagai akun Admin cloud.

1. Buat akun Admin melalui Firebase Authentication dengan email yang kamu kendalikan.
2. Verifikasi email akun tersebut.
3. Jalankan skrip Admin SDK dari lingkungan operator tepercaya yang memiliki Application Default Credentials:

```bash
cd backend
npm install
node scripts/set-admin-claim.js admin@domainmu.id
```

Skrip memasang custom claim `admin: true` dan membuat profil Admin. Pengguna harus logout lalu login kembali agar token baru memuat claim tersebut. Jangan pernah memasang Admin claim dari aplikasi Flutter.

## 3. Backend AI OpenAI

Backend berada di folder `backend/` dan menggunakan Node.js 22.

```bash
cd backend
npm install
cp .env.example .env
```

Isi `OPENAI_API_KEY` hanya pada `.env` lokal atau secret manager hosting. Jangan memasukkannya ke `--dart-define`, Dart source, Git, atau file APK.

Jalankan lokal:

```bash
npm start
```

Backend memerlukan Firebase Admin credentials untuk memverifikasi Firebase ID token. Pada Google Cloud Run gunakan service account runtime dengan izin Firebase Authentication verify-token. Endpoint yang disediakan:

- `GET /health`
- `POST /chat`
- `POST /realtime-token`

Kedua endpoint AI mewajibkan bearer Firebase ID token dan email terverifikasi.

Deploy ke Google Cloud Run (contoh wilayah Jakarta `asia-southeast2`):

1. Buat secret bernama `OPENAI_API_KEY` di Google Cloud Secret Manager dan masukkan API key melalui Console. Jangan menaruh key pada command history atau source code.
2. Pastikan Cloud Run runtime service account memiliki izin membaca secret tersebut (`Secret Manager Secret Accessor`). Firebase Admin SDK memakai identitas runtime untuk memverifikasi Firebase ID token.
3. Dari terminal, masuk ke folder `backend`, pilih project Google Cloud yang sama, lalu deploy:

```bash
gcloud auth login
gcloud config set project PROJECT_ID_KAMU
gcloud run deploy mendylime-ai --source . --region asia-southeast2 --allow-unauthenticated --set-secrets=OPENAI_API_KEY=OPENAI_API_KEY:latest --set-env-vars=REQUIRE_FIREBASE_AUTH=true,OPENAI_MODEL=gpt-4.1-mini,OPENAI_REALTIME_MODEL=gpt-realtime-2.1
```

4. Simpan URL HTTPS Cloud Run yang ditampilkan. Cloud Run dibuat dapat menerima HTTP publik karena aplikasi HP perlu mengaksesnya, tetapi endpoint AI tetap memverifikasi Firebase ID token dan email terverifikasi.
5. Jika project Firebase dan Google Cloud berbeda, pastikan backend memakai project Firebase yang benar melalui konfigurasi service account/project ID.

Jangan mengirim API key kepada ChatGPT. Setelah deploy, catat URL HTTPS backend.

## 4. Menjalankan Flutter

Dari folder root proyek:

```bash
flutter pub get
flutter run --dart-define=MENDYLIME_API_BASE_URL=https://URL-BACKEND-KAMU
```

Untuk HP Android fisik, gunakan URL HTTPS backend. Jangan gunakan `localhost` atau `10.0.2.2` untuk backend yang berjalan di laptop kecuali jaringan dan alamatnya memang disiapkan untuk HP tersebut.

Tombol equalizer/gelombang pada Teman Cerita AI membuka percakapan OpenAI Realtime dua arah melalui WebRTC menggunakan model `gpt-realtime-2.1` dan token sementara. Tombol mikrofon terpisah tetap tersedia untuk dikte Speech-to-Text dengan balasan TTS. Referensi teknis: https://developers.openai.com/api/docs/guides/voice-webrtc?voice-api=realtime

## 5. Data dan sinkronisasi

- Mood, jurnal, skrining, chat AI, notifikasi personal, sesi relaksasi, dan preferensi disimpan lokal serta disinkronkan ke dokumen privat Firebase pengguna saat login terverifikasi.
- Firestore Android menggunakan cache offline dan antrean tulis; snapshot cloud dipantau agar perubahan dari perangkat lain dapat masuk saat online.
- Artikel, kontak bantuan, dan notifikasi broadcast menggunakan dokumen konfigurasi global yang hanya dapat ditulis Admin.
- Chat mahasiswa-psikolog menggunakan koleksi `professional_chats` dan subkoleksi `messages`, dengan akses peserta dibatasi oleh Firestore Rules.
- Data yang sudah tersimpan lokal sebelum Firebase dipakai akan dicocokkan berdasarkan email saat login pertama dan ID lokal dimigrasikan ke Firebase UID.

## 6. Pengujian wajib sebelum dipakai sungguhan

1. Buat dua akun mahasiswa dan satu akun psikolog; verifikasi semua email.
2. Masuk sebagai Admin cloud, setujui akun psikolog, lalu login ulang sebagai mahasiswa.
3. Kirim chat mahasiswa ke psikolog dan balas dari perangkat kedua.
4. Catat mood/jurnal pada perangkat A, tutup aplikasi, login perangkat B, dan periksa hasil sinkronisasi.
5. Matikan internet, catat mood/jurnal, aktifkan internet kembali, pastikan data muncul di perangkat lain.
6. Uji AI teks dan Realtime voice pada HP Android fisik dengan mikrofon dan speaker.
7. Uji akun yang tidak berhak membaca data pengguna lain dan pastikan Firestore Rules menolaknya.
8. Jalankan `flutter analyze`, `flutter test`, dan `flutter build apk --release`.

**Status penting:** integrasi kode pada proyek sudah disiapkan, tetapi belum dapat dinyatakan lulus build/runtime sebelum pemilik menambahkan konfigurasi Firebase, men-deploy backend, memasang API key pada server, menjalankan `flutter pub get`, dan melakukan pengujian dua perangkat. APK release juga masih memerlukan signing key milik pemilik aplikasi.
