String newId() => DateTime.now().microsecondsSinceEpoch.toString();

String formatWaktu(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year}  ${two(t.hour)}:${two(t.minute)}';
}

String formatTanggal(DateTime t) {
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${t.day} ${bulan[t.month - 1]} ${t.year}';
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Akun pengguna (mahasiswa atau admin). Password disimpan dalam bentuk hash + salt.
class AppUser {
  final String id;
  final String nama;
  final String email;
  final String programStudi;
  final String passwordHash;
  final String salt; // kosong untuk akun lama (sebelum salt diterapkan)
  final String role; // 'mahasiswa', 'psikolog', atau 'admin'
  final String statusAkun; // 'aktif', 'menunggu', 'ditolak'
  final String nomorProfesional;
  final String bidangKeahlian;

  const AppUser({
    required this.id,
    required this.nama,
    required this.email,
    required this.programStudi,
    required this.passwordHash,
    required this.role,
    this.salt = '',
    this.statusAkun = 'aktif',
    this.nomorProfesional = '',
    this.bidangKeahlian = '',
  });

  bool get isAdmin => role == 'admin';
  bool get isPsychologist => role == 'psikolog';
  bool get isApproved => statusAkun == 'aktif';

  AppUser copyWith({String? nama, String? programStudi, String? passwordHash, String? salt, String? statusAkun}) {
    return AppUser(
      id: id,
      nama: nama ?? this.nama,
      email: email,
      programStudi: programStudi ?? this.programStudi,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role,
      salt: salt ?? this.salt,
      statusAkun: statusAkun ?? this.statusAkun,
      nomorProfesional: nomorProfesional,
      bidangKeahlian: bidangKeahlian,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'email': email,
        'programStudi': programStudi,
        'passwordHash': passwordHash,
        'salt': salt,
        'role': role,
        'statusAkun': statusAkun,
        'nomorProfesional': nomorProfesional,
        'bidangKeahlian': bidangKeahlian,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        nama: j['nama'] as String,
        email: j['email'] as String,
        programStudi: j['programStudi'] as String,
        passwordHash: j['passwordHash'] as String,
        salt: (j['salt'] as String?) ?? '',
        role: j['role'] as String,
        statusAkun: (j['statusAkun'] as String?) ?? 'aktif',
        nomorProfesional: (j['nomorProfesional'] as String?) ?? '',
        bidangKeahlian: (j['bidangKeahlian'] as String?) ?? '',
      );
}

/// Catatan mood harian (FR-04, FR-05) beserta faktor pemicu.
class MoodEntry {
  final String id;
  final String userId;
  final int tingkat; // 1 (sangat buruk) sampai 5 (sangat baik)
  final String catatan;
  final List<String> faktor;
  final DateTime waktu;

  const MoodEntry({
    required this.id,
    required this.userId,
    required this.tingkat,
    required this.catatan,
    required this.waktu,
    this.faktor = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'tingkat': tingkat,
        'catatan': catatan,
        'faktor': faktor,
        'waktu': waktu.toIso8601String(),
      };

  factory MoodEntry.fromJson(Map<String, dynamic> j) => MoodEntry(
        id: j['id'] as String,
        userId: j['userId'] as String,
        tingkat: j['tingkat'] as int,
        catatan: j['catatan'] as String,
        faktor: ((j['faktor'] as List?) ?? const []).map((e) => e as String).toList(),
        waktu: DateTime.parse(j['waktu'] as String),
      );
}

/// Jurnal pribadi (FR-09, FR-10) dengan kategori.
class JournalEntry {
  final String id;
  final String userId;
  final String judul;
  final String isi;
  final String kategori;
  final DateTime waktu;

  const JournalEntry({
    required this.id,
    required this.userId,
    required this.judul,
    required this.isi,
    required this.waktu,
    this.kategori = 'Refleksi Diri',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'judul': judul,
        'isi': isi,
        'kategori': kategori,
        'waktu': waktu.toIso8601String(),
      };

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: j['id'] as String,
        userId: j['userId'] as String,
        judul: j['judul'] as String,
        isi: j['isi'] as String,
        kategori: (j['kategori'] as String?) ?? 'Refleksi Diri',
        waktu: DateTime.parse(j['waktu'] as String),
      );
}

/// Satu sesi latihan relaksasi yang diselesaikan atau dimulai (FR-12).
class RelaxSession {
  final String id;
  final String userId;
  final DateTime waktu;

  const RelaxSession({required this.id, required this.userId, required this.waktu});

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'waktu': waktu.toIso8601String(),
      };

  factory RelaxSession.fromJson(Map<String, dynamic> j) => RelaxSession(
        id: j['id'] as String,
        userId: j['userId'] as String,
        waktu: DateTime.parse(j['waktu'] as String),
      );
}

/// Hasil skrining awal (FR-07, FR-08, FR-18).
class ScreeningResult {
  final String id;
  final String userId;
  final List<int> jawaban;
  final int skor;
  final String level; // Rendah, Sedang, Tinggi
  final bool darurat;
  final DateTime waktu;

  const ScreeningResult({
    required this.id,
    required this.userId,
    required this.jawaban,
    required this.skor,
    required this.level,
    required this.darurat,
    required this.waktu,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'jawaban': jawaban,
        'skor': skor,
        'level': level,
        'darurat': darurat,
        'waktu': waktu.toIso8601String(),
      };

  factory ScreeningResult.fromJson(Map<String, dynamic> j) => ScreeningResult(
        id: j['id'] as String,
        userId: j['userId'] as String,
        jawaban: (j['jawaban'] as List).map((e) => e as int).toList(),
        skor: j['skor'] as int,
        level: j['level'] as String,
        darurat: j['darurat'] as bool,
        waktu: DateTime.parse(j['waktu'] as String),
      );
}

/// Artikel edukasi (FR-11, UC-16).
class Article {
  final String id;
  final String judul;
  final String kategori;
  final String ringkasan;
  final String isi;
  final DateTime waktu;

  const Article({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.ringkasan,
    required this.isi,
    required this.waktu,
  });

  Article copyWith({String? judul, String? kategori, String? ringkasan, String? isi}) {
    return Article(
      id: id,
      judul: judul ?? this.judul,
      kategori: kategori ?? this.kategori,
      ringkasan: ringkasan ?? this.ringkasan,
      isi: isi ?? this.isi,
      waktu: waktu,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'kategori': kategori,
        'ringkasan': ringkasan,
        'isi': isi,
        'waktu': waktu.toIso8601String(),
      };

  factory Article.fromJson(Map<String, dynamic> j) => Article(
        id: j['id'] as String,
        judul: j['judul'] as String,
        kategori: (j['kategori'] as String?) ?? 'Umum',
        ringkasan: j['ringkasan'] as String,
        isi: j['isi'] as String,
        waktu: DateTime.parse(j['waktu'] as String),
      );
}

/// Informasi bantuan dan rujukan (FR-14, UC-18). Dapat diperbarui admin.
class HelpContact {
  final String id;
  final String nama;
  final String keterangan;
  final String kontak;

  const HelpContact({
    required this.id,
    required this.nama,
    required this.keterangan,
    required this.kontak,
  });

  HelpContact copyWith({String? nama, String? keterangan, String? kontak}) {
    return HelpContact(
      id: id,
      nama: nama ?? this.nama,
      keterangan: keterangan ?? this.keterangan,
      kontak: kontak ?? this.kontak,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'keterangan': keterangan,
        'kontak': kontak,
      };

  factory HelpContact.fromJson(Map<String, dynamic> j) => HelpContact(
        id: j['id'] as String,
        nama: j['nama'] as String,
        keterangan: j['keterangan'] as String,
        kontak: j['kontak'] as String,
      );
}

/// Notifikasi (FR-13). userId null berarti untuk semua pengguna.
class AppNotification {
  final String id;
  final String? userId;
  final String judul;
  final String isi;
  final DateTime waktu;
  final List<String> dibacaOleh;

  AppNotification({
    required this.id,
    required this.userId,
    required this.judul,
    required this.isi,
    required this.waktu,
    List<String>? dibacaOleh,
  }) : dibacaOleh = dibacaOleh ?? <String>[];

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'judul': judul,
        'isi': isi,
        'waktu': waktu.toIso8601String(),
        'dibacaOleh': dibacaOleh,
      };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        userId: j['userId'] as String?,
        judul: j['judul'] as String,
        isi: j['isi'] as String,
        waktu: DateTime.parse(j['waktu'] as String),
        dibacaOleh: (j['dibacaOleh'] as List).map((e) => e as String).toList(),
      );
}

/// Pesan pada Chat AI (FR-16) atau Chat Profesional (FR-15).
class ChatMessage {
  final String id;
  final String userId;
  final String jenis; // 'ai' atau 'profesional'
  final String pengirim; // 'user', 'bot', atau 'psikolog'
  final String teks;
  final DateTime waktu;
  final String? psikologId; // akun psikolog tujuan; null untuk chat AI/data lama

  const ChatMessage({
    required this.id,
    required this.userId,
    required this.jenis,
    required this.pengirim,
    required this.teks,
    required this.waktu,
    this.psikologId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'jenis': jenis,
        'psikologId': psikologId,
        'pengirim': pengirim,
        'teks': teks,
        'waktu': waktu.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        userId: j['userId'] as String,
        jenis: j['jenis'] as String,
        pengirim: j['pengirim'] as String,
        teks: j['teks'] as String,
        waktu: DateTime.parse(j['waktu'] as String),
        psikologId: j['psikologId'] as String?,
      );
}
