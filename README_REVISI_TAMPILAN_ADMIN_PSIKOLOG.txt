REVISI TAMPILAN ROLE ADMIN DAN PSIKOLOG - MENDYLIME

File yang diubah:
1. lib/screens/admin_screen.dart
2. lib/screens/psychologist_screen.dart

Perubahan Admin:
- Header sambutan admin dengan identitas panel.
- Kartu statistik dengan ikon dan warna aksen.
- Informasi privasi data agregat.
- Menu pengelolaan akun mahasiswa, verifikasi psikolog, konten edukasi,
  informasi bantuan, dan notifikasi yang lebih terstruktur.
- Fungsi halaman pengelolaan yang sudah ada tetap dipertahankan.

Perubahan Psikolog:
- Header profil profesional dan status aktif.
- Kartu ringkasan percakapan dan pesan yang perlu dibalas.
- Pencarian nama/email mahasiswa.
- Filter semua percakapan dan percakapan yang perlu dibalas.
- Kartu inbox dan tampilan bubble chat yang diperbarui.
- Fungsi kirim pesan tetap menggunakan AppStore yang sudah ada.

Cara memasang:
1. Backup dua file lama.
2. Salin lib/screens/admin_screen.dart dan lib/screens/psychologist_screen.dart
   dari ZIP revisi ke folder lib/screens/ proyek.
3. Jalankan flutter pub get.
4. Jalankan flutter analyze.
5. Jalankan aplikasi dan masuk dengan akun role admin serta psikolog.

Catatan:
- Tidak ada perubahan pada struktur database, model, login, atau role.
- Percakapan psikolog pada proyek ini masih disimpan lokal sesuai implementasi
  AppStore. Sinkronisasi antarperangkat memerlukan backend.
- Flutter SDK tidak tersedia pada lingkungan pembuatan file ini sehingga
  flutter analyze dan pengujian emulator belum dijalankan.
