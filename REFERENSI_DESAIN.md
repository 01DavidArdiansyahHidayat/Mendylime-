# Referensi Desain Mendylime

Dokumen ini mencatat alasan di balik arah desain revisi: biru sebagai warna utama, tampilan yang tenang, dan penghindaran pola yang sering terlihat seperti hasil generator AI.

## Arah warna

- **Biru utama:** #2162D5 (tombol, ikon, fokus, pilihan aktif). Tint biru untuk latar, dan #174BB5 untuk keadaan tekan.
- **Latar:** #F5F8FD, biru-abu sangat terang. Netral dan tidak mencolok.
- **Teks:** #1B2A41 untuk judul dan isi, #5B6B82 untuk keterangan.
- **Status:** merah, hijau, dan oranye hanya dipakai untuk arti status, bukan dekorasi.

## Referensi aplikasi dan desain kesehatan

1. **Perancangan UI aplikasi tidur untuk kampanye Halodoc (Universitas Tarumanagara, 2020).** Ini studi desain mahasiswa, bukan UI resmi Halodoc. Palet memakai navy dan dusty blue untuk kesan aman dan tenang, dengan magenta hanya sebagai aksen tombol dan navigasi. Jurnal: https://journal.untar.ac.id/index.php/Rupaka/article/view/13603/8315
2. **Analisis UI/UX Halodoc (Telkom University, Demandia, 2023).** Kajian menemukan hubungan positif antara kualitas UI/UX dan motivasi pengguna layanan kesehatan. https://journals.telkomuniversity.ac.id/demandia/article/download/4685/2021
3. **Stillwater, konsep aplikasi wellness (Kombai).** Gaya datar dan minimal, kanvas putih gading, wordmark biru-abu yang tenang, dan huruf sans polos. https://kombai.com/gallery/app-pages/account-setup-web-47/
4. **Be Me, desain UI aplikasi mental health (Widyatama, 2024).** Skema warna malam dengan ungu dan biru dipilih untuk kesan menenangkan. https://journal.widyatama.ac.id/index.php/visualideas/article/download/1297/1001/6204

Catatan: sebagian besar hasil pencarian berupa studi desain dan portofolio, bukan tangkapan layar resmi dari aplikasi. Karena itu, referensi di atas dipakai untuk prinsip (warna tenang, kanvas terang, biru sebagai kepercayaan), bukan untuk meniru tampilan tertentu.

## Ciri desain generik yang dihindari

Sumber yang membahas ciri-ciri desain hasil AI secara konsisten menyebut hal berikut:

- Gradien warna ungu, pink, atau neon, termasuk gradien pada tombol dan teks.
- Glassmorphism dan cahaya berpendar pada aksen gelap.
- Emoji sebagai ikon atau hiasan.
- Kartu seragam dengan sudut membulat dan bayangan lembut.
- Label kapital kecil di atas setiap judul, serta pemisah "•" atau "·" pada teks meta.
- Kutipan miring dan teks dekoratif yang tidak membantu navigasi.
- Hero terpusat dengan tiga kartu fitur yang identik.

Sumber: https://pub.towardsai.net/10-signs-of-ai-generated-design-and-how-to-make-yours-not-look-like-it-482ff7da81fc dan https://impeccable.style/slop

## Yang diterapkan pada aplikasi

| Pola generik | Perubahan |
|---|---|
| Gradien pink-toska di tombol, drawer, dan lingkaran napas | Biru solid |
| Ombak dan lapisan dekoratif di login | Header biru solid dengan logo di kartu putih |
| Bayangan berpendar dan bayangan lembut pada kartu | Kartu datar dengan garis tepi |
| Emoji pada sapaan | Dihapus |
| Label kapital di atas kartu | Diganti kalimat biasa |
| Grid empat kartu identik | Satu kartu daftar |
| Pill status "Layanan Aktif" yang hanya hiasan | Dihapus |
