// Konten statis aplikasi. Pertanyaan skrining adalah contoh dan perlu
// divalidasi oleh tenaga profesional sebelum dipakai secara resmi.

const List<String> moodLabels = [
  '', 'Sangat sedih', 'Sedih', 'Biasa saja', 'Senang', 'Sangat senang',
];

/// Emoji untuk setiap tingkat mood. Indeks 0 tidak dipakai.
const List<String> moodEmoji = [
  '', '😢', '😔', '😐', '🙂', '😄',
];

const List<String> screeningOptions = [
  'Tidak pernah',
  'Kadang-kadang',
  'Sering',
  'Hampir setiap hari',
];

const List<String> screeningQuestions = [
  'Dalam dua minggu terakhir, seberapa sering kamu merasa sedih atau murung?',
  'Seberapa sering kamu kehilangan minat pada kegiatan yang biasanya kamu sukai?',
  'Seberapa sering kamu sulit tidur atau tidur terlalu banyak?',
  'Seberapa sering kamu merasa cemas atau gelisah tanpa alasan yang jelas?',
  'Seberapa sering kamu merasa lelah atau kekurangan energi?',
  'Seberapa sering kamu merasa tidak berharga atau bersalah berlebihan?',
  'Seberapa sering kamu kesulitan berkonsentrasi saat belajar atau membaca?',
  'Seberapa sering kamu memiliki pikiran untuk menyakiti diri sendiri?',
];

/// Hasil perhitungan skrining (UC-24) dan indikasi darurat (UC-25).
class ScreeningOutcome {
  final int skor;
  final String level;
  final bool darurat;

  const ScreeningOutcome(this.skor, this.level, this.darurat);
}

ScreeningOutcome hitungSkrining(List<int> jawaban) {
  final skor = jawaban.fold<int>(0, (a, b) => a + b);
  // Pertanyaan terakhir menyangkut pikiran menyakiti diri. Jika dijawab
  // di atas "Tidak pernah", sistem menampilkan arahan darurat.
  final darurat = jawaban.length > 7 && jawaban[7] > 0;
  final String level;
  if (skor <= 6) {
    level = 'Rendah';
  } else if (skor <= 13) {
    level = 'Sedang';
  } else {
    level = 'Tinggi';
  }
  return ScreeningOutcome(skor, level, darurat);
}

class ArticleSeed {
  final String judul;
  final String kategori;
  final String ringkasan;
  final String isi;

  const ArticleSeed(this.judul, this.kategori, this.ringkasan, this.isi);
}

const List<String> kategoriArtikel = [
  'Semua', 'Stres', 'Tidur', 'Kecemasan', 'Kebiasaan', 'Bantuan',
];

const List<ArticleSeed> seedArticles = [
  ArticleSeed(
    'Mengenal Stres pada Mahasiswa',
    'Stres',
    'Apa itu stres, dan tanda-tanda yang sering muncul saat kuliah.',
    'Stres adalah respons tubuh dan pikiran terhadap tekanan. Mahasiswa sering '
        'mengalaminya saat menghadapi tugas, ujian, atau perubahan lingkungan.\n\n'
        'Tanda yang umum: sulit berkonsentrasi, mudah marah, lelah terus-menerus, '
        'dan perubahan pola tidur atau makan.\n\n'
        'Mengenali tanda ini adalah langkah pertama. Mencatat mood dan menulis '
        'jurnal bisa membantu kamu melihat pola yang berulang.',
  ),
  ArticleSeed(
    'Pentingnya Tidur yang Cukup',
    'Tidur',
    'Tidur berpengaruh pada suasana hati dan daya konsentrasi.',
    'Kurang tidur membuat emosi lebih mudah naik turun dan menurunkan kemampuan '
        'belajar.\n\n'
        'Beberapa kebiasaan yang membantu: tidur dan bangun di jam yang sama setiap '
        'hari, mengurangi layar satu jam sebelum tidur, dan menghindari kafein di '
        'sore hari.',
  ),
  ArticleSeed(
    'Teknik Pernapasan untuk Menenangkan Diri',
    'Kecemasan',
    'Latihan napas sederhana saat merasa cemas.',
    'Saat cemas, napas sering menjadi pendek dan cepat. Latihan pernapasan dapat '
        'membantu tubuh kembali tenang.\n\n'
        'Coba pola 4-4-4: tarik napas selama 4 detik, tahan 4 detik, lalu hembuskan '
        'selama 4 detik. Ulangi beberapa kali. Latihan ini tersedia di menu Relaksasi.',
  ),
  ArticleSeed(
    'Mengelola Kecemasan Saat Ujian',
    'Kecemasan',
    'Persiapan belajar dan cara menenangkan diri menjelang ujian.',
    'Kecemasan ujian adalah hal yang umum. Pecah materi menjadi bagian kecil, '
        'buat jadwal belajar yang realistis, dan beri jeda setiap 45 sampai 60 menit.\n\n'
        'Saat pikiran mulai berlarian, kembali ke napas dan fokus pada hal yang bisa '
        'kamu kerjakan sekarang.',
  ),
  ArticleSeed(
    'Membangun Kebiasaan Sehat Harian',
    'Kebiasaan',
    'Rutinitas kecil yang membantu menjaga kondisi emosi.',
    'Kebiasaan kecil seperti makan teratur, bergerak sebentar setiap hari, dan '
        'berbincang dengan teman dapat membantu menjaga suasana hati.\n\n'
        'Mulai dari satu kebiasaan yang mudah, lalu tambahkan perlahan.',
  ),
  ArticleSeed(
    'Kapan Harus Mencari Bantuan',
    'Bantuan',
    'Tanda bahwa kamu perlu berbicara dengan tenaga profesional.',
    'Mencari bantuan adalah langkah yang tepat, bukan tanda kelemahan.\n\n'
        'Pertimbangkan untuk menghubungi psikolog atau layanan konseling jika '
        'perasaan sedih, cemas, atau lelah berlangsung lebih dari dua minggu dan '
        'mengganggu kuliah, tidur, atau hubungan dengan orang lain.\n\n'
        'Jika kamu merasa tidak aman atau berpikir untuk menyakiti diri sendiri, '
        'segera hubungi 112 atau minta bantuan orang terdekat.',
  ),
];

class HelpSeed {
  final String nama;
  final String keterangan;
  final String kontak;

  const HelpSeed(this.nama, this.keterangan, this.kontak);
}

const List<HelpSeed> defaultHelpContacts = [
  HelpSeed(
    'Layanan Darurat',
    'Jika kamu atau orang lain berada dalam bahaya, segera hubungi.',
    '112',
  ),
  HelpSeed(
    'SEJIWA (layanan kesehatan jiwa)',
    'Layanan informasi dan konseling kesehatan jiwa.',
    '119 ext 8',
  ),
  HelpSeed(
    'Layanan konseling kampus',
    'Hubungi unit kemahasiswaan atau layanan konseling di kampusmu.',
    'Lihat informasi di kampus',
  ),
  HelpSeed(
    'Puskesmas terdekat',
    'Pemeriksaan dan rujukan layanan kesehatan jiwa dasar.',
    'Datang langsung ke puskesmas',
  ),
];

class RelaxExercise {
  final String id;
  final String judul;
  final String deskripsi;
  final int menit;
  final List<String> langkah;

  const RelaxExercise(this.id, this.judul, this.deskripsi, this.menit, this.langkah);
}

const List<RelaxExercise> relaxExercises = [
  RelaxExercise(
    'napas',
    'Pernapasan 4-4-4',
    'Tarik napas, tahan, lalu hembuskan. Cocok saat cemas.',
    2,
    [],
  ),
  RelaxExercise(
    'grounding',
    'Grounding 5-4-3-2-1',
    'Fokuskan perhatian pada lingkungan sekitarmu lewat panca indra.',
    3,
    [
      'Sebutkan 5 hal yang bisa kamu lihat.',
      'Sebutkan 4 hal yang bisa kamu sentuh.',
      'Sebutkan 3 hal yang bisa kamu dengar.',
      'Sebutkan 2 hal yang bisa kamu cium.',
      'Sebutkan 1 hal yang bisa kamu rasakan di mulut.',
    ],
  ),
  RelaxExercise(
    'tubuh',
    'Pindai Tubuh',
    'Perhatikan bagian tubuh satu per satu untuk melepas ketegangan.',
    4,
    [
      'Duduk atau berbaring dengan nyaman, tutup mata jika ingin.',
      'Perhatikan kepala dan wajah. Lepaskan rahang yang tegang.',
      'Perhatikan bahu dan leher. Turunkan bahu perlahan.',
      'Perhatikan dada dan perut. Rasakan napas yang masuk dan keluar.',
      'Perhatikan kaki dan telapak kaki. Biarkan tubuh terasa berat dan rileks.',
    ],
  ),
];

const List<String> quickReplies = [
  'Saya merasa cemas',
  'Saya sulit tidur',
  'Saya stres dengan kuliah',
  'Saya merasa sedih',
];

// ---- Label dan konten tampilan sesuai referensi desain ----

/// Label untuk tab Mood Tracker (indeks 1 sampai 5 sama dengan tingkat mood).
const List<String> trackerLabels = [
  '', 'Sangat Buruk', 'Buruk', 'Biasa Saja', 'Baik', 'Sangat Baik',
];

const List<String> trackerIcons = [
  '', '🌧️', '☁️', '🌱', '🌿', '✨',
];

/// Label untuk kartu "Cek Mood Harian" di beranda.
const List<String> homeMoodLabels = [
  '', 'Sedih', 'Gundah', 'Netral', 'Baik', 'Tenang',
];

const List<String> homeMoodEmoji = [
  '', '😢', '😟', '😐', '🙂', '😌',
];

/// Gambar emoji mood untuk kartu "Cek Mood Harian" di beranda.
/// Indeks sama dengan tingkat mood: 1 Sedih ... 5 Tenang.
const List<String> homeMoodImages = [
  '',
  'assets/images/mood_sedih.png',
  'assets/images/mood_gundah.png',
  'assets/images/mood_netral.png',
  'assets/images/mood_baik.png',
  'assets/images/mood_tenang.png',
];

const List<String> faktorPemicu = [
  'Tugas/Kuliah',
  'Ujian Tengah Semester',
  'Pertemanan',
  'Tidur Kurang',
  'Keluarga',
  'Finansial',
];

const List<String> kategoriJurnal = [
  'Kuliah & Skripsi',
  'Refleksi Diri',
  'Tenang & Bersyukur',
];

const List<String> inspirasiMenulis = [
  'Apa satu hal kecil yang membuatmu tersenyum hari ini?',
  'Apa yang paling kamu syukuri minggu ini?',
  'Kapan terakhir kali kamu merasa tenang? Apa yang membantu saat itu?',
  'Apa satu hal yang ingin kamu lepaskan hari ini?',
];

const List<String> refleksiHarian = [
  'Tidak apa-apa untuk beristirahat sejenak di tengah deadline dan kuliah. Kamu berharga dan tidak harus menyelesaikan semuanya hari ini.',
  'Kemajuan kecil tetap kemajuan. Rayakan langkah hari ini, sekecil apa pun.',
  'Perasaanmu valid. Beri dirimu ruang untuk merasakannya tanpa menghakimi.',
  'Kamu tidak harus selalu kuat. Meminta bantuan adalah bagian dari menjaga diri.',
];

const List<String> hariNama = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

String tanggalIndonesia(DateTime t) {
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${hariNama[t.weekday - 1]}, ${t.day} ${bulan[t.month - 1]}';
}
