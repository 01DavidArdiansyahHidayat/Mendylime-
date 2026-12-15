MENDYLIME UI REVISI
===================

Isi paket:
- lib/ : folder kode Flutter dari ZIP yang kamu unggah, dengan revisi pada login, registrasi, halaman lupa password, dan splash.
- assets/images/logo.png : logo MendlyMe baru yang kamu kirim.
- assets/images/forgot_illustration.jpg : ilustrasi pemulihan password.
- assets/images/security_illustration.jpg : ilustrasi keamanan/verifikasi.

PENTING:
ZIP sumber yang kamu unggah hanya berisi folder lib, bukan seluruh proyek Flutter. Karena itu paket ini bukan pengganti seluruh proyek. Salin folder lib dan assets/images ke root proyek Flutter yang sudah ada (backup folder lama terlebih dahulu).

Pastikan pubspec.yaml memiliki deklarasi aset berikut (jika belum ada):
  flutter:
    assets:
      - assets/images/logo.png
      - assets/images/forgot_illustration.jpg
      - assets/images/security_illustration.jpg

Jangan membuat blok `flutter:` kedua jika sudah ada. Tambahkan daftar aset tersebut ke blok yang sudah ada.

Setelah menyalin:
  flutter pub get
  flutter analyze
  flutter run -d chrome

Catatan fitur:
- Tombol sosial Google/Apple/Facebook pada login hanya menampilkan pesan bahwa autentikasi sosial belum diaktifkan. Tidak ada backend OAuth di sumber yang diberikan.
- Pemulihan password dan OTP tetap mengikuti mekanisme demo lokal yang ada di kode sumber.
- Belum bisa mengklaim lolos kompilasi karena Flutter SDK tidak tersedia di lingkungan pemeriksaan ini.
