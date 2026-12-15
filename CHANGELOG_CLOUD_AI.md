# Catatan perubahan Cloud + AI

## Diterapkan pada source

- Registrasi mahasiswa/psikolog memakai Firebase Authentication Email/Password dan mengirim verifikasi email.
- Login Firebase menolak akun yang belum memverifikasi email.
- Profil role/status disimpan di Firestore; status psikolog default `menunggu`.
- Admin cloud menggunakan Firebase custom claim `admin`, bukan role yang bisa dipilih dari aplikasi.
- Reset password memakai alur email Firebase, bukan OTP lokal 123456.
- Perubahan profil dan password diarahkan ke Firebase Authentication/Firestore.
- Data pribadi pengguna disimpan lokal melalui SharedPreferences dan disinkronkan ke Firestore setelah sesi Firebase aktif.
- Listener Firestore dipasang agar perubahan cloud masuk kembali ke aplikasi saat online.
- Artikel, kontak bantuan, dan broadcast disediakan melalui konfigurasi global yang hanya dapat ditulis Admin.
- Chat mahasiswa-psikolog menggunakan Firestore conversation dan message stream dengan aturan peserta.
- AI teks memakai OpenAI Responses API melalui backend Node.js yang memverifikasi Firebase ID token.
- AI voice Realtime memakai WebRTC dan token sementara dari backend; API key permanen tidak berada di APK.
- Fallback AI offline tetap ada dan ditandai sebagai respons berbasis aturan, bukan AI generatif.
- Panduan setup, Firestore Rules, skrip claim Admin, dan konfigurasi backend disertakan.

## Belum dapat diverifikasi di lingkungan pengerjaan

- `flutter pub get`, `flutter analyze`, `flutter test`, dan build APK tidak dijalankan karena Flutter/Dart SDK tidak tersedia di lingkungan ini.
- `pubspec.lock` akan diperbarui saat `flutter pub get` di komputer pemilik proyek.
- Firebase belum aktif sampai pemilik menambahkan `android/app/google-services.json`, membuat Firestore, dan menerapkan `firestore.rules`.
- Backend belum di-deploy dan belum menerima `OPENAI_API_KEY`.
- Uji dua perangkat, uji offline-online, dan uji mikrofon/speaker Android fisik masih wajib dilakukan.
- Snapshot data pribadi disimpan dalam satu dokumen per pengguna; untuk penggunaan skala besar/riwayat sangat panjang, migrasikan ke dokumen per-record agar tidak mendekati batas ukuran dokumen Firestore dan kurangi risiko konflik snapshot serentak.
- Push notification FCM belum diimplementasikan. Sinkronisasi chat aktif saat aplikasi dan listener berjalan.
- Penghapusan akun cloud dan cascade penghapusan riwayat chat perlu backend tepercaya sebelum produksi.
- Release signing key belum disediakan.
