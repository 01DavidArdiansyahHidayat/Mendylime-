import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/content.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';

/// Dashboard admin dengan ringkasan dan pintasan pengelolaan.
/// Isi mood, jurnal, dan hasil skrining pribadi mahasiswa tidak ditampilkan.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Future<void> _keluar(BuildContext context) async {
    final ok = await konfirmasi(context, 'Keluar dari panel admin?');
    if (!ok || !context.mounted) return;
    appStore.logout();
    if (context.mounted) keLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Semantics(
          label: 'Logo Mendylime',
          child: Image.asset(
            'assets/images/logo.png',
            height: 38,
            width: 145,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            errorBuilder: (context, error, stackTrace) {
              return const Text(
                'Mendylime',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              );
            },
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _keluar(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final user = appStore.currentUser;
          final nama = user?.nama ?? 'Admin';
          final pending = appStore.psychologistApplications
              .where((u) => u.statusAkun == 'menunggu')
              .length;

          const columns = 2;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                children: [
                  _AdminWelcomeCard(nama: nama),
                  const SizedBox(height: 22),
                  const _AdminSectionHeading(
                    title: 'Ringkasan sistem',
                    subtitle: 'Gambaran aktivitas aplikasi secara keseluruhan',
                  ),
                  GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.75,
                    children: [
                      _AdminMetric(
                        label: 'Akun mahasiswa',
                        value: appStore.students.length,
                        icon: Icons.people_alt_outlined,
                        color: AppColors.blue,
                      ),
                      _AdminMetric(
                        label: 'Catatan mood',
                        value: appStore.jumlahMood,
                        icon: Icons.favorite_border_rounded,
                        color: const Color(0xFFDA6C8A),
                      ),
                      _AdminMetric(
                        label: 'Jurnal',
                        value: appStore.jumlahJurnal,
                        icon: Icons.menu_book_rounded,
                        color: const Color(0xFF7A70C8),
                      ),
                      _AdminMetric(
                        label: 'Skrining',
                        value: appStore.jumlahSkrining,
                        icon: Icons.fact_check_outlined,
                        color: const Color(0xFFE09A37),
                      ),
                      _AdminMetric(
                        label: 'Skrining tingkat tinggi',
                        value: appStore.skriningTinggi,
                        icon: Icons.health_and_safety_outlined,
                        color: AppColors.danger,
                      ),
                      _AdminMetric(
                        label: 'Artikel edukasi',
                        value: appStore.articles.length,
                        icon: Icons.auto_stories_outlined,
                        color: AppColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2FF),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: const Color(0xFFD8E6FF),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: AppColors.blue,
                          size: 21,
                        ),
                        SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'Privasi mahasiswa tetap dijaga. Panel ini hanya menampilkan angka agregat, bukan isi mood, jurnal, atau jawaban skrining pribadi.',
                            style: TextStyle(
                              color: AppColors.textDark,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _AdminSectionHeading(
                    title: 'Pengelolaan aplikasi',
                    subtitle: 'Atur pengguna dan konten Mendylime',
                  ),
                  _AdminActionTile(
                    icon: Icons.people_alt_outlined,
                    title: 'Akun mahasiswa',
                    subtitle: '${appStore.students.length} akun terdaftar',
                    tint: const Color(0xFFEAF2FF),
                    iconColor: AppColors.blue,
                    onTap: () => _open(
                      context,
                      const _DaftarAkunPage(),
                    ),
                  ),
                  _AdminActionTile(
                    icon: Icons.verified_user_outlined,
                    title: 'Verifikasi psikolog',
                    subtitle: pending == 0
                        ? 'Tidak ada pengajuan tertunda'
                        : '$pending pengajuan menunggu pemeriksaan',
                    tint: const Color(0xFFFFF4E5),
                    iconColor: const Color(0xFFD58B22),
                    badge: pending > 0 ? '$pending' : null,
                    onTap: () => _open(
                      context,
                      const _VerifikasiPsikologPage(),
                    ),
                  ),
                  _AdminActionTile(
                    icon: Icons.article_outlined,
                    title: 'Konten edukasi',
                    subtitle: '${appStore.articles.length} artikel tersedia',
                    tint: const Color(0xFFE8F7EF),
                    iconColor: AppColors.success,
                    onTap: () => _open(
                      context,
                      const _KontenPage(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _AdminSectionHeading(
                    title: 'Informasi dan komunikasi',
                    subtitle:
                        'Kelola informasi yang ditampilkan kepada mahasiswa',
                  ),
                  _AdminActionTile(
                    icon: Icons.support_agent_rounded,
                    title: 'Informasi bantuan',
                    subtitle:
                        '${appStore.allHelp.length} kontak bantuan tersedia',
                    tint: const Color(0xFFF1EDFF),
                    iconColor: const Color(0xFF7966C4),
                    onTap: () => _open(
                      context,
                      const _BantuanPage(),
                    ),
                  ),
                  _AdminActionTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Kirim notifikasi',
                    subtitle: 'Buat pengumuman untuk mahasiswa',
                    tint: const Color(0xFFFFEDEF),
                    iconColor: const Color(0xFFD65D70),
                    onTap: () => _open(
                      context,
                      const _KirimNotifikasiPage(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Mendylime • Panel Pengelola',
                      style: TextStyle(
                        color: AppColors.textGrey.withAlpha(180),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }
}

class _AdminWelcomeCard extends StatelessWidget {
  final String nama;

  const _AdminWelcomeCard({required this.nama});

  @override
  Widget build(BuildContext context) {
    final firstName =
        nama.trim().isEmpty ? 'Admin' : nama.trim().split(' ').first;

    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 21),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.blueDark,
                  AppColors.blue,
                  Color(0xFF4B8BE8),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  'Selamat datang, $firstName',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Kelola layanan dan pantau ringkasan aktivitas Mendylime dari satu tempat.',
                  style: TextStyle(
                    color: Colors.white.withAlpha(225),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      Icons.security_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Akses pengelolaan sistem',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            right: -27,
            top: -40,
            child: IgnorePointer(
              child: Container(
                width: 145,
                height: 145,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(22),
                ),
              ),
            ),
          ),
          Positioned(
            right: 42,
            bottom: -56,
            child: IgnorePointer(
              child: Container(
                width: 125,
                height: 125,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withAlpha(28),
                    width: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminSectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _AdminSectionHeading({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminMetric extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  const _AdminMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F2C55),
            blurRadius: 13,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const Spacer(),
              Text(
                '$value',
                style: TextStyle(
                  color: color,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;
  final Color iconColor;
  final String? badge;
  final VoidCallback onTap;

  const _AdminActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.iconColor,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x070F2C55),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textGrey,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0D9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        color: Color(0xFF9A6110),
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                  ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textGrey,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DaftarAkunPage extends StatelessWidget {
  const _DaftarAkunPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Akun mahasiswa')),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final list = appStore.students;

          if (list.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyState(
                icon: Icons.people_outline,
                judul: 'Belum ada akun',
                sub: 'Akun mahasiswa yang mendaftar akan muncul di sini.',
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              for (final u in list)
                AppCard(
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.blue.withAlpha(40),
                        child: Text(
                          u.nama.isEmpty ? '?' : u.nama[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.nama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              u.email,
                              style: const TextStyle(
                                color: AppColors.textGrey,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              u.programStudi,
                              style: const TextStyle(
                                color: AppColors.textGrey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus akun',
                        icon: const Icon(
                          Icons.person_remove_outlined,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          final ok = await konfirmasi(
                            context,
                            'Hapus akun ${u.nama} beserta datanya?',
                          );

                          if (!ok || !context.mounted) return;

                          appStore.deleteStudent(u.id);

                          if (context.mounted) {
                            tampilkanPesan(context, 'Akun dihapus');
                          }
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _KontenPage extends StatelessWidget {
  const _KontenPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konten edukasi')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const _ArtikelFormPage(),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Tambah artikel'),
      ),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final list = appStore.allArticles;

          if (list.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyState(
                icon: Icons.article_outlined,
                judul: 'Belum ada artikel',
                sub: 'Tambahkan artikel edukasi pertama.',
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
            children: [
              for (final a in list)
                AppCard(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _ArtikelFormPage(artikel: a),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.judul,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              a.kategori,
                              style: const TextStyle(
                                color: AppColors.blue,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          final ok = await konfirmasi(
                            context,
                            'Hapus artikel "${a.judul}"?',
                          );

                          if (!ok || !context.mounted) return;

                          appStore.deleteArticle(a.id);

                          if (context.mounted) {
                            tampilkanPesan(context, 'Artikel dihapus');
                          }
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ArtikelFormPage extends StatefulWidget {
  final Article? artikel;

  const _ArtikelFormPage({this.artikel});

  @override
  State<_ArtikelFormPage> createState() => _ArtikelFormPageState();
}

class _ArtikelFormPageState extends State<_ArtikelFormPage> {
  late final TextEditingController _judul =
      TextEditingController(text: widget.artikel?.judul ?? '');

  late final TextEditingController _ringkasan =
      TextEditingController(text: widget.artikel?.ringkasan ?? '');

  late final TextEditingController _isi =
      TextEditingController(text: widget.artikel?.isi ?? '');

  late String _kategori = widget.artikel?.kategori ?? 'Stres';

  List<String> get _pilihanKategori =>
      kategoriArtikel.where((k) => k != 'Semua').toList();

  @override
  void dispose() {
    _judul.dispose();
    _ringkasan.dispose();
    _isi.dispose();
    super.dispose();
  }

  void _simpan() {
    final artikel = widget.artikel;

    final err = artikel == null
        ? appStore.addArticle(
            judul: _judul.text,
            kategori: _kategori,
            ringkasan: _ringkasan.text,
            isi: _isi.text,
          )
        : appStore.updateArticle(
            id: artikel.id,
            judul: _judul.text,
            kategori: _kategori,
            ringkasan: _ringkasan.text,
            isi: _isi.text,
          );

    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          artikel == null ? 'Artikel ditambahkan' : 'Artikel diperbarui',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.artikel == null ? 'Tambah artikel' : 'Ubah artikel',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          TextField(
            controller: _judul,
            decoration: const InputDecoration(labelText: 'Judul'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _kategori,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [
              for (final k in _pilihanKategori)
                DropdownMenuItem(
                  value: k,
                  child: Text(k),
                ),
            ],
            onChanged: (v) {
              setState(() => _kategori = v ?? _kategori);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ringkasan,
            decoration: const InputDecoration(labelText: 'Ringkasan'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _isi,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'Isi artikel',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Simpan',
            onPressed: _simpan,
          ),
        ],
      ),
    );
  }
}

class _BantuanPage extends StatelessWidget {
  const _BantuanPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Informasi bantuan')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const _BantuanFormPage(),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Tambah kontak'),
      ),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final list = appStore.allHelp;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
            children: [
              for (final h in list)
                AppCard(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _BantuanFormPage(item: h),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.nama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              h.kontak,
                              style: const TextStyle(
                                color: AppColors.blue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          final ok = await konfirmasi(
                            context,
                            'Hapus kontak "${h.nama}"?',
                          );

                          if (!ok || !context.mounted) return;

                          appStore.deleteHelp(h.id);

                          if (context.mounted) {
                            tampilkanPesan(context, 'Kontak dihapus');
                          }
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BantuanFormPage extends StatefulWidget {
  final HelpContact? item;

  const _BantuanFormPage({this.item});

  @override
  State<_BantuanFormPage> createState() => _BantuanFormPageState();
}

class _BantuanFormPageState extends State<_BantuanFormPage> {
  late final TextEditingController _nama =
      TextEditingController(text: widget.item?.nama ?? '');

  late final TextEditingController _keterangan =
      TextEditingController(text: widget.item?.keterangan ?? '');

  late final TextEditingController _kontak =
      TextEditingController(text: widget.item?.kontak ?? '');

  @override
  void dispose() {
    _nama.dispose();
    _keterangan.dispose();
    _kontak.dispose();
    super.dispose();
  }

  void _simpan() {
    final item = widget.item;

    final err = item == null
        ? appStore.addHelp(
            nama: _nama.text,
            keterangan: _keterangan.text,
            kontak: _kontak.text,
          )
        : appStore.updateHelp(
            id: item.id,
            nama: _nama.text,
            keterangan: _keterangan.text,
            kontak: _kontak.text,
          );

    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Informasi bantuan disimpan'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.item == null ? 'Tambah kontak' : 'Ubah kontak',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          TextField(
            controller: _nama,
            decoration: const InputDecoration(labelText: 'Nama layanan'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _keterangan,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Keterangan',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _kontak,
            decoration: const InputDecoration(
              labelText: 'Nomor atau cara menghubungi',
            ),
          ),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Simpan',
            onPressed: _simpan,
          ),
        ],
      ),
    );
  }
}

class _KirimNotifikasiPage extends StatefulWidget {
  const _KirimNotifikasiPage();

  @override
  State<_KirimNotifikasiPage> createState() => _KirimNotifikasiPageState();
}

class _KirimNotifikasiPageState extends State<_KirimNotifikasiPage> {
  final _judul = TextEditingController();
  final _isi = TextEditingController();

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  void _kirim() {
    final err = appStore.sendBroadcast(
      judul: _judul.text,
      isi: _isi.text,
    );

    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }

    _judul.clear();
    _isi.clear();

    tampilkanPesan(context, 'Notifikasi terkirim');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kirim notifikasi')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          TextField(
            controller: _judul,
            decoration: const InputDecoration(labelText: 'Judul'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _isi,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Isi pesan',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Kirim',
            onPressed: _kirim,
          ),
        ],
      ),
    );
  }
}

class _VerifikasiPsikologPage extends StatelessWidget {
  const _VerifikasiPsikologPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Psikolog'),
      ),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final list = appStore.psychologistApplications;

          if (list.isEmpty) {
            return const Center(
              child: Text('Belum ada pengajuan akun Psikolog.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final u = list[index];
              final pending = u.statusAkun == 'menunggu';

              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u.nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(u.email),
                    Text('Nomor profesional: ${u.nomorProfesional}'),
                    Text('Bidang keahlian: ${u.bidangKeahlian}'),
                    const SizedBox(height: 8),
                    Text(
                      'Status: ${u.statusAkun}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: pending
                            ? AppColors.orange
                            : (u.isApproved
                                ? AppColors.success
                                : AppColors.danger),
                      ),
                    ),
                    if (pending) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(
                              Icons.check_circle_outline,
                            ),
                            label: const Text('Setujui'),
                            onPressed: () async {
                              final error = await appStore.reviewPsychologist(
                                u.id,
                                approve: true,
                              );

                              if (!context.mounted) return;

                              tampilkanPesan(
                                context,
                                error ?? 'Akun Psikolog berhasil disetujui.',
                              );
                            },
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.close),
                            label: const Text('Tolak'),
                            onPressed: () async {
                              final ok = await konfirmasi(
                                context,
                                'Tolak pengajuan ${u.nama}?',
                              );

                              if (!ok || !context.mounted) return;

                              final error = await appStore.reviewPsychologist(
                                u.id,
                                approve: false,
                              );

                              if (!context.mounted) return;

                              tampilkanPesan(
                                context,
                                error ?? 'Pengajuan Psikolog ditolak.',
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
