# Changelog Perbaikan Mendylime

Catatan ini merekam perubahan yang dikerjakan lewat percakapan. Perubahan yang dilakukan langsung di komputer lain tidak tercatat di sini.

## Status cepat

| No | Perubahan | File | Status |
|---|---|---|---|
| 1 | Pesan validasi dan pesan login di field yang benar | `lib/screens/login_screen.dart` | Diterapkan |
| 2 | Pesan merah hilang saat field diubah (validasi ulang) | `lib/screens/login_screen.dart` | Diterapkan |
| 7 | Email salah dibedakan dari email dan password salah, berdasarkan kecocokan sandi | `lib/data/app_store.dart`, `lib/screens/login_screen.dart` | Diterapkan |
| 8 | Lupa password: pesan email di bawah field, bukan snackbar | `lib/screens/forgot_password_screen.dart` | Diterapkan |
| 9 | Ubah kata sandi di profil: pesan di bawah field, dan kolom kosong tidak lagi tersimpan | `lib/screens/profile_tab.dart` | Diterapkan |
| 10 | Lupa password langkah OTP dan password baru: pesan di bawah field, bukan snackbar | `lib/screens/forgot_password_screen.dart` | Diterapkan |
| 11 | Kartu Cek Mood Harian: emoji teks diganti gambar emoji dari zip | `lib/screens/home_screen.dart`, `lib/data/content.dart`, `assets/images/mood_*.png` | Diterapkan |
| 12 | Kartu mood: latar putih dihapus dan diberi bayangan di belakang emoji | `lib/screens/home_screen.dart`, `assets/images/mood_*.png` | Diterapkan |
| 3 | Aturan satu sumber "boleh masuk" (`cekBolehMasuk`) | `lib/data/app_store.dart` | Diusulkan, belum diterapkan |
| 4 | Pemulihan sesi memeriksa akun dan status psikolog | `lib/data/app_store.dart` | Diusulkan, belum diterapkan |
| 5 | Koreksi README soal `google_fonts` | `README_REVISI_UI.txt` | Diusulkan, belum diterapkan |
| 6 | Teks "New Login" diganti bahasa Indonesia | `lib/screens/forgot_password_screen.dart` | Diusulkan, belum diterapkan |

## Perubahan 1: pesan login per field

Aturan yang diminta:

| Kondisi | Pesan di field email | Pesan di field password |
|---|---|---|
| Email kosong | Email harus diisi | (tidak ada) |
| Password kosong | (tidak ada) | Password harus diisi |
| Keduanya kosong | Email harus diisi | Password harus diisi |
| Password salah, email terdaftar | (tidak ada) | Password salah |
| Email tidak terdaftar, password terisi | (tidak ada) | Email dan password salah |
| Format email tidak valid | Email salah | (tidak ada) |

Perubahan kode:
- `_validateEmail`: teks "Email wajib diisi" menjadi "Email harus diisi". Teks "Format email tidak valid" menjadi "Email salah".
- `_validatePassword`: teks "Password wajib diisi" menjadi "Password harus diisi".
- `_submit`, cabang `EMAIL_SALAH`: sebelumnya mengisi `_emailLoginError` dengan "Email tidak terdaftar". Sekarang mengisi `_passwordLoginError` dengan "Email dan password salah".
- `_submit`, cabang `PASSWORD_SALAH`: tetap mengisi `_passwordLoginError` dengan "Password salah".

Catatan desain: kalau email tidak terdaftar, sistem tidak punya akun untuk dicocokkan dengan password. Karena itu "email salah saja" dengan password terisi tidak bisa dibedakan dari "email dan password salah". Pesan "Email salah" di field email saat ini hanya muncul untuk format email yang tidak valid.

## Perubahan 2: pesan merah hilang saat diperbaiki

Masalah: `AuthField` memakai `TextFormField` tanpa `autovalidateMode`. Pesan error hanya diperbarui saat `validate()` dipanggil, yaitu saat tombol login ditekan. Akibatnya pesan merah tidak hilang saat pengguna mengetik ulang.

Perubahan kode:
- `_onEmailChanged` dan `_onPasswordChanged` sekarang memanggil `_formKey.currentState?.validate()` setelah membersihkan state error.
- Aman karena pesan dari server hanya muncul setelah kedua field lolos validasi lokal. Validasi ulang tidak akan memunculkan pesan "harus diisi" yang keliru.

## Perubahan 7: email salah dibedakan dari email dan password salah

Aturan yang diminta:

| Kondisi | Pesan di field email | Pesan di field password |
|---|---|---|
| Email tidak terdaftar, sandi cocok dengan akun lain | Email salah | |
| Email tidak terdaftar, sandi tidak cocok dengan akun mana pun | | Email dan password salah |

Perubahan kode:
- `AppStore.login()`: jika email tidak ditemukan, sandi yang diketik dicocokkan dengan semua akun (hash SHA-256 dengan salt masing-masing). Jika cocok, kembalikan `EMAIL_SALAH`. Jika tidak, kembalikan `EMAIL_DAN_PASSWORD_SALAH`.
- `_submit` di `login_screen.dart`: `EMAIL_SALAH` mengisi `_emailLoginError` dengan "Email salah". `EMAIL_DAN_PASSWORD_SALAH` mengisi `_passwordLoginError` dengan "Email dan password salah".

Catatan keamanan: pesan ini memberi tahu penyerang bahwa sebuah sandi valid untuk akun tertentu, tanpa menyebut akunnya. Untuk prototipe lokal ini diterima, tetapi tidak cocok untuk aplikasi dengan pengguna nyata. Pesan login yang aman seharusnya selalu "Email atau password salah" dan tidak membedakan kasus.

## Perubahan 8: lupa password, pesan di bawah field email

Aturan yang diminta:

| Kondisi | Pesan di field email |
|---|---|
| Email kosong atau hanya spasi | Email harus diisi |
| Format email tidak valid | Email salah |
| Email tidak terdaftar (termasuk akun admin) | Email salah |

Perubahan kode:
- Sebelumnya langkah email memakai `tampilkanPesan` (snackbar), jadi pesannya muncul di bawah layar, bukan di bawah kolom email.
- Field email sekarang dibungkus `Form` dengan `validator: _validateEmailRecovery` dan `onChanged: _onEmailChanged`, sama seperti pola di login.
- `_lanjutEmail()` memvalidasi form dulu. Jika email tidak terdaftar, `_emailError` diisi "Email salah" lalu form divalidasi ulang.
- Saat pengguna mengetik ulang, pesan merah lama hilang. Email baru dicek lagi saat tombol kirim ditekan.
- Dua snackbar di langkah email dihapus. Snackbar di langkah OTP dan password baru tidak diubah.

Batasan: langkah OTP dan password baru masih memakai snackbar, dan OTP 123456 serta pemulihan tanpa verifikasi masih berupa mekanisme demo lokal. Ini sudah dicatat di kode.

## Perubahan 9: ubah kata sandi di profil

Aturan yang diminta:

| Kondisi | Pesan di field |
|---|---|
| Kata sandi baru kosong | Kata sandi harus diisi (field kata sandi baru) |
| Kata sandi baru kurang dari 6 karakter | Password minimal 6 karakter (field kata sandi baru) |
| Kolom ulang kosong | Ulangi kata sandi harus diisi (field ulangi) |
| Kata sandi dan ulangnya berbeda | Kata sandi tidak sama (field ulangi) |

Perubahan kode:
- Sebelumnya semua pesan muncul sebagai snackbar. Sekarang setiap pesan disimpan di `_errSandi` atau `_errUlang` dan ditampilkan lewat `errorText`.
- Bug sebelumnya: jika kedua kolom kosong, dialog tetap memanggil `updateProfile` dan menampilkan "Kata sandi diperbarui", padahal sandi tidak berubah. Sekarang kolom kosong ditolak sebelum penyimpanan.
- Pesan error dari `updateProfile` juga ditampilkan di field kata sandi baru.
- Mengetik ulang di field mana pun menghapus pesan merah di field tersebut.

Catatan: bagian "Privasi & bantuan" di profil hanya berisi menu tanpa field input (Kebijakan privasi, Syarat & ketentuan, Hapus data pribadi, Hapus akun). Karena itu perubahan ini diterapkan pada dialog ubah kata sandi, satu-satunya form di bagian tersebut yang punya input dan validasi.

## Perubahan 10: lupa password, langkah OTP dan password baru

Aturan yang diminta: pesan error ditampilkan di bawah kolom input, bukan sebagai snackbar. Ini sama dengan langkah email (perubahan 8).

| Langkah | Kondisi | Pesan di bawah field |
|---|---|---|
| OTP | Kode kosong | Kode OTP harus diisi |
| OTP | Kode bukan 123456 | Kode demo tidak sesuai. Gunakan 123456. |
| Password baru | Kosong | Password baru harus diisi |
| Password baru | Kurang dari 6 karakter | Password minimal 6 karakter |
| Password baru | Error dari penyimpanan | Pesan error dari `resetPasswordByEmail` |
| Konfirmasi | Kosong | Konfirmasi password harus diisi |
| Konfirmasi | Tidak sama dengan password baru | Konfirmasi password belum sama |

Perubahan kode:
- Field OTP dibungkus `Form` (`_otpFormKey`) dengan `_validateOtp`. Field password dan konfirmasi dibungkus `Form` (`_passFormKey`) dengan `_validatePasswordBaru` dan `_validateKonfirmasi`.
- Pesan dari server disimpan di `_otpError`, `_passError`, dan `_confirmError`. Pesan ini dihapus dan divalidasi ulang saat field diubah.
- Semua `tampilkanPesan` di file ini dihapus. Pesan sukses "Password demo berhasil diperbarui" tetap memakai `tampilkanPesanGlobal`.

Catatan: pesan "Konfirmasi password belum sama" muncul saat tombol simpan ditekan, bukan saat mengetik. Ini sama dengan perilaku login.

## Perubahan 11: gambar emoji mood di beranda

Kartu "Cek Mood Harian" sekarang memakai gambar emoji dari zip, bukan teks emoji.

Perubahan kode:
- Lima file dari `emoji_mendylime_terpisah.zip` disalin ke `assets/images/` dengan nama `mood_sedih.png`, `mood_gundah.png`, `mood_netral.png`, `mood_baik.png`, dan `mood_tenang.png`.
- `content.dart`: ditambahkan `homeMoodImages`, berisi path gambar dengan indeks sesuai tingkat mood (1 sampai 5).
- `home_screen.dart`, `_tile()`: `Text(homeMoodEmoji[...])` diganti `Image.asset(homeMoodImages[tingkat])`. Gambar dibungkus lingkaran putih (`ClipOval`) karena latar gambar asli berwarna putih dan akan terlihat seperti kotak di atas tile biru muda. File asli tidak diubah.

Catatan: emoji teks di `MoodFace` (widgets/common.dart) dan di tab Mood masih memakai teks. Belum diganti karena di luar kartu beranda yang diminta.

## Perubahan 12: latar putih dihapus dan bayangan emoji

Perubahan kode:
- File PNG emoji di `assets/images/mood_*.png` diganti versi yang latar putihnya transparan. Latar dihapus dengan flood fill dari keempat sudut, sehingga hanya area putih yang terhubung ke tepi yang dihapus. Detail putih di dalam emoji tetap ada.
- Lingkaran putih di `_tile()` dihapus. Ini menghapus `Container` dengan `BoxShape.circle` dan `ClipOval`.
- Bayangan dibuat dengan salinan emoji yang digelapkan (`ColorFilter` warna `0x66000000`, `BlendMode.srcATop`), diburamkan (`ImageFiltered` sigma 3), lalu digeser 3 piksel ke bawah. Bayangan mengikuti bentuk emoji, bukan lingkaran.
- Ditambahkan `import 'dart:ui' show ImageFilter;`. Import itu dibatasi `show` supaya tidak bentrok dengan kelas `Image` dari Material.

Catatan: file PNG asli dari zip tidak diubah. Versi sebelum perubahan ini masih ada di `Mendylime_Revisi/assets/images` pada v7.

## Usulan yang belum diterapkan

### 3. Aturan "boleh masuk" di satu tempat
Saat ini aturan psikolog yang belum aktif ditulis di `login()`, dan tidak dipakai di pemulihan sesi. Usulan: fungsi `cekBolehMasuk(AppUser)` dipakai oleh keduanya.

### 4. Pemulihan sesi
`load()` menerima ID sesi tanpa memeriksa akun. Akibatnya psikolog yang sudah ditolak tetap masuk ke `HomeScreen` saat aplikasi dibuka ulang. Usulan: sesi hanya dipulihkan jika akun ada dan `cekBolehMasuk` mengizinkan.

### 5. README
`README_REVISI_UI.txt` menyebut dependency `google_fonts` dan Google Fonts. Kenyataannya tidak ada `google_fonts` di `pubspec.yaml` maupun kode. Poppins dimuat dari aset lokal, dan itu sudah benar.

### 6. Teks Inggris
`forgot_password_screen.dart` punya judul langkah `'New Login'`, sedangkan UI lainnya berbahasa Indonesia.

## Verifikasi

- Pemeriksaan pertama: simulasi 11 skenario login terhadap aturan di atas, 11 dari 11 lulus.
- Pemeriksaan kedua: keseimbangan kurung sama dengan versi asli, pesan baru ada, pesan lama hilang, dan hanya `login_screen.dart` yang berubah. 19 dari 19 lulus.
- Perubahan 12: 21 dari 21 aset lulus (RGBA, sudut transparan, pusat buram, detail putih terjaga). Kurung seimbang. Pratinjau bayangan dibuat dengan PIL sebagai kasar, karena efek Flutter tidak bisa dijalankan di sini.
- Perubahan 11: pemetaan 5 tingkat mood ke file (20 dari 20 lulus), dan kurung seimbang di kedua file kode. Isi file aset identik dengan zip.
- Perubahan 10: simulasi 11 skenario OTP dan password baru, 11 dari 11 lulus. Keseimbangan kurung terjaga, dan tidak ada `tampilkanPesan` tersisa di file ini.
- Perubahan 9: simulasi 8 skenario dialog ubah kata sandi, 8 dari 8 lulus. Keseimbangan kurung terjaga, dan dialog tidak lagi memakai snackbar.
- Perubahan 8: simulasi 9 skenario langkah email (kasus 8 diuji ulang dengan ekspektasi perilaku yang benar), 9 dari 9 lulus. Keseimbangan kurung terjaga, dua snackbar langkah email hilang.
- Perubahan 7: simulasi 11 skenario dengan hash SHA-256 dan salt yang sama seperti Dart, 11 dari 11 lulus. Keseimbangan kurung kedua file kode terjaga, dan `login()` hanya dipanggil dari `login_screen.dart`.

Batasan: Flutter SDK tidak tersedia di lingkungan ini, jadi kode belum dikompilasi. Jalankan `flutter analyze` dan `flutter run -d chrome` untuk memastikan.
