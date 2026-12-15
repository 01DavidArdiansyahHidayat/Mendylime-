/// Balasan Chat AI dengan batasan keamanan (FR-16, FR-18).
/// Ini aturan sederhana, bukan model AI. Tidak memberi diagnosis atau resep obat.
class ChatReply {
  final String teks;
  final bool darurat;

  const ChatReply(this.teks, {this.darurat = false});
}

const List<String> _kataDarurat = [
  'bunuh diri',
  'ingin mati',
  'mau mati',
  'menyakiti diri',
  'melukai diri',
  'tidak ingin hidup',
  'lebih baik mati',
  'akhiri hidup',
];

const List<String> _kataDiagnosis = [
  'diagnosis',
  'diagnosa',
  'depresi',
  'resep',
  'obat apa',
  'dosis',
];

bool _mengandung(String teks, List<String> kata) {
  return kata.any((k) => teks.contains(k));
}

/// Mengecek apakah pesan berisi indikasi darurat.
bool pesanMengandungDarurat(String pesan) =>
    _mengandung(pesan.toLowerCase(), _kataDarurat);

ChatReply balasAi(String pesan) {
  final p = pesan.toLowerCase();

  if (_mengandung(p, _kataDarurat)) {
    return const ChatReply(
      'Aku khawatir mendengar perasaanmu, dan kamu tidak perlu menghadapinya sendirian. '
      'Segera hubungi 112 atau layanan darurat terdekat, atau minta bantuan orang '
      'terpercaya yang ada di dekatmu sekarang. Kamu juga bisa menghubungi SEJIWA di 119 ext 8.',
      darurat: true,
    );
  }

  if (_mengandung(p, _kataDiagnosis)) {
    return const ChatReply(
      'Aku tidak bisa memberikan diagnosis atau resep obat. Untuk hal itu, silakan '
      'berkonsultasi dengan psikolog atau dokter. Aku bisa membantu kamu menenangkan '
      'diri atau menyusun apa yang kamu rasakan.',
    );
  }

  if (_mengandung(p, ['cemas', 'khawatir', 'panik', 'gelisah'])) {
    return const ChatReply(
      'Rasa cemas itu wajar, terutama saat banyak hal terasa menumpuk. Coba latihan '
      'pernapasan 4-4-4 di menu Relaksasi. Apa yang paling membuatmu khawatir saat ini?',
    );
  }

  if (_mengandung(p, ['sedih', 'murung', 'menangis', 'kesepian'])) {
    return const ChatReply(
      'Terima kasih sudah membagikan perasaanmu. Menulis di jurnal bisa membantu kamu '
      'memahami apa yang terjadi. Apakah ada seseorang yang bisa kamu ajak bicara hari ini?',
    );
  }

  if (_mengandung(p, ['tidur', 'insomnia', 'begadang'])) {
    return const ChatReply(
      'Kualitas tidur sangat memengaruhi suasana hati. Coba tidur dan bangun di jam yang '
      'sama setiap hari dan kurangi layar sebelum tidur. Sudah berapa lama kamu sulit tidur?',
    );
  }

  if (_mengandung(p, ['stres', 'stress', 'tugas', 'kuliah', 'skripsi', 'ujian'])) {
    return const ChatReply(
      'Tekanan kuliah memang bisa terasa berat. Coba pecah tugasmu menjadi langkah kecil '
      'dan beri jeda di antaranya. Bagian mana yang paling membebanimu sekarang?',
    );
  }

  if (_mengandung(p, ['marah', 'kesal', 'jengkel'])) {
    return const ChatReply(
      'Kemarahan adalah emosi yang wajar. Cobalah berhenti sejenak dan tarik napas dalam '
      'sebelum bereaksi. Apa yang memicu perasaan itu?',
    );
  }

  return const ChatReply(
    'Terima kasih sudah bercerita. Aku ingin memahami lebih lanjut: apa yang paling '
    'terasa berat untukmu belakangan ini?',
  );
}
