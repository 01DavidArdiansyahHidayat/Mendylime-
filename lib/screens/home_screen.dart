
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/content.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';
import 'chat_screen.dart';
import 'education_screen.dart';
import 'forgot_password_screen.dart';
import 'help_screen.dart';
import 'journal_tab.dart';
import 'mood_tab.dart';
import 'notification_screen.dart';
import 'profile_tab.dart';
import 'relaxation_screen.dart';
import 'screening_tab.dart';

/// Halaman utama mahasiswa: lima tab (Beranda, Mood, Jurnal, Teman AI, Profil).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const _judul = [
    '',
    'Mood Tracker',
    'Jurnal Pribadi',
    'Teman Cerita AI',
    'Profil'
  ];

  void _pilih(int i) => setState(() => _index = i);

  Widget _body() {
    switch (_index) {
      case 0:
        return _BerandaTab(onPilihTab: _pilih);
      case 1:
        return const MoodTab();
      case 2:
        return const JournalTab();
      case 3:
        return const ChatTab();
      default:
        return const ProfileTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = appStore.currentUser;
    final inisial = (user?.nama.trim().isNotEmpty ?? false)
        ? user!.nama.trim()[0].toUpperCase()
        : '?';

    return Scaffold(
      key: _scaffoldKey,
      drawer: _MendylimeDrawer(
        onPilihTab: _pilih,
      ),
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Buka menu',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () =>
              _scaffoldKey.currentState?.openDrawer(),
        ),
        title: _index == 0
            ? Image.asset('assets/images/logo.png', height: 36)
            : Text(
                _judul[_index],
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
        actions: [
          ListenableBuilder(
            listenable: appStore,
            builder: (context, _) {
              final belumDibaca = appStore.unreadCount;

              return IconButton(
                tooltip: 'Notifikasi',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationScreen(),
                  ),
                ),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none_rounded),
                    if (belumDibaca > 0)
                      Positioned(
                        right: -1,
                        top: -1,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          GestureDetector(
            onTap: () => _pilih(4),
            child: Padding(
              padding: const EdgeInsets.only(
                right: 14,
                left: 4,
              ),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.blue,
                child: Text(
                  inisial,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: _body()),
      bottomNavigationBar: _FloatingNav(
        index: _index,
        onPilih: _pilih,
      ),
    );
  }
}

/// Navigasi bawah berbentuk pill mengambang.
class _FloatingNav extends StatelessWidget {
  final int index;
  final void Function(int) onPilih;

  const _FloatingNav({
    required this.index,
    required this.onPilih,
  });

  static const _ikon = [
    Icons.home_outlined,
    Icons.sentiment_satisfied_alt_outlined,
    Icons.edit_note_outlined,
    Icons.forum_outlined,
    Icons.person_outline,
  ];

  static const _ikonTerpilih = [
    Icons.home_rounded,
    Icons.sentiment_satisfied_alt,
    Icons.edit_note,
    Icons.forum,
    Icons.person,
  ];

  static const _label = [
    'Beranda',
    'Mood',
    'Jurnal',
    'Teman AI',
    'Profil',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.blue.withAlpha(45),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(
              color: AppColors.blue.withAlpha(70),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: List.generate(_ikon.length, (i) {
              final terpilih = i == index;

              return Expanded(
                child: Tooltip(
                  message: _label[i],
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => onPilih(i),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(
                          milliseconds: 200,
                        ),
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: terpilih
                              ? AppColors.blue
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          terpilih
                              ? _ikonTerpilih[i]
                              : _ikon[i],
                          color: terpilih
                              ? AppColors.white
                              : AppColors.textGrey,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Menu burger utama agar fitur penting mudah ditemukan.
class _MendylimeDrawer extends StatelessWidget {
  final void Function(int index) onPilihTab;

  const _MendylimeDrawer({
    required this.onPilihTab,
  });

  @override
  Widget build(BuildContext context) {
    final user = appStore.currentUser;

    void pilih(Widget halaman) {
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => halaman),
      );
    }

    void tab(int index) {
      Navigator.pop(context);
      onPilihTab(index);
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(
                20,
                24,
                20,
                20,
              ),
              decoration: const BoxDecoration(
                color: AppColors.blue,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 180,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?.nama ?? 'Pengguna Mendylime',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    user?.email ?? 'Ruang tenang untuk dirimu',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.white.withAlpha(215),
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Beranda'),
              onTap: () => tab(0),
            ),
            ListTile(
              leading: const Icon(Icons.mood_outlined),
              title: const Text('Mood Tracker'),
              onTap: () => tab(1),
            ),
            ListTile(
              leading: const Icon(Icons.edit_note_outlined),
              title: const Text('Jurnal Pribadi'),
              onTap: () => tab(2),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Teman Cerita AI'),
              onTap: () => tab(3),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.assignment_outlined),
              title: const Text('Skrining Awal'),
              onTap: () => pilih(const _SkriningPage()),
            ),
            ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('Edukasi'),
              onTap: () => pilih(const EducationScreen()),
            ),
            ListTile(
              leading: const Icon(
                Icons.self_improvement_outlined,
              ),
              title: const Text('Relaksasi'),
              onTap: () => pilih(const RelaxationScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Chat Profesional'),
              onTap: () => pilih(
                const ChatScreen(jenis: 'profesional'),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.notifications_none,
              ),
              title: const Text('Notifikasi'),
              onTap: () => pilih(const NotificationScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Bantuan & Rujukan'),
              onTap: () => pilih(const HelpScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Profil'),
              onTap: () => tab(4),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Lupa Password'),
              onTap: () =>
                  pilih(const ForgotPasswordScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Keluar Akun'),
              onTap: () async {
                Navigator.pop(context);

                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Keluar dari akun?'),
                    content: const Text(
                      'Kamu perlu masuk kembali untuk membuka data akun.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () =>
                            Navigator.pop(context, true),
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                );

                if (ok == true && context.mounted) {
                  appStore.logout();
                  Navigator.of(context)
                      .pushNamedAndRemoveUntil(
                    '/',
                    (route) => false,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Tab Teman AI di navigasi bawah.
class ChatTab extends StatelessWidget {
  const ChatTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const ChatBody(jenis: 'ai');
  }
}

/// Bagian biru di atas beranda.
class _HeaderBeranda extends StatelessWidget {
  final String tanggal;
  final String namaDepan;

  const _HeaderBeranda({
    required this.tanggal,
    required this.namaDepan,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(30),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              64,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.blueDark,
                  AppColors.blue,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tanggal,
                  style: TextStyle(
                    color: AppColors.white.withAlpha(220),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  'Halo, $namaDepan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 25,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Bagaimana perasaanmu saat ini di sela kesibukan kampus?',
                  style: TextStyle(
                    color: AppColors.white.withAlpha(230),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -34,
            top: -54,
            child: IgnorePointer(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withAlpha(18),
                ),
              ),
            ),
          ),
          Positioned(
            right: 58,
            bottom: 14,
            child: IgnorePointer(
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withAlpha(28),
                    width: 1.5,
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

class _BerandaTab extends StatelessWidget {
  final void Function(int index) onPilihTab;

  const _BerandaTab({
    required this.onPilihTab,
  });

  void _buka(BuildContext context, Widget halaman) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => halaman),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appStore,
      builder: (context, _) {
        final user = appStore.currentUser;
        final namaDepan =
            (user?.nama ?? 'Mahasiswa').split(' ').first;
        final sekarang = DateTime.now();
        final refleksi =
            refleksiHarian[sekarang.day % refleksiHarian.length];

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderBeranda(
                tanggal: tanggalIndonesia(sekarang),
                namaDepan: namaDepan,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, -40),
                      child: _CekMoodCard(
                        onCatat: () => onPilihTab(1),
                      ),
                    ),
                    _KartuRefleksi(
                      teks: refleksi,
                      onNapas: () => _buka(
                        context,
                        const RelaxationScreen(),
                      ),
                    ),
                    if (appStore.pengingatMood &&
                        !appStore.sudahMoodHariIni)
                      _PengingatMood(
                        onTap: () => onPilihTab(1),
                      ),
                    _TrenMingguanCard(
                      data: appStore.moodMingguIni,
                    ),
                    const SectionTitle('Akses cepat'),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceAround,
                        children: [
                          _KategoriAkses(
                            icon: Icons.edit_note_outlined,
                            label: 'Jurnal',
                            sub: 'Tulis perasaanmu',
                            onTap: () => onPilihTab(2),
                          ),
                          _KategoriAkses(
                            icon: Icons.assignment_outlined,
                            label: 'Skrining',
                            sub: 'Cek kondisimu',
                            onTap: () => _buka(
                              context,
                              const _SkriningPage(),
                            ),
                          ),
                          _KategoriAkses(
                            icon: Icons.self_improvement,
                            label: 'Relaksasi',
                            sub: 'Napas & grounding',
                            onTap: () => _buka(
                              context,
                              const RelaxationScreen(),
                            ),
                          ),
                          _KategoriAkses(
                            icon: Icons.school_outlined,
                            label: 'Edukasi',
                            sub: 'Artikel & tips',
                            onTap: () => _buka(
                              context,
                              const EducationScreen(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _BantuanCard(
                      onTap: () => _buka(
                        context,
                        const HelpScreen(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Halaman skrining dari akses cepat.
class _SkriningPage extends StatelessWidget {
  const _SkriningPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Skrining Awal'),
      ),
      body: const SafeArea(
        child: ScreeningTab(),
      ),
    );
  }
}

/// Kartu Cek Mood Harian dengan lima pilihan emoji.
class _CekMoodCard extends StatefulWidget {
  final VoidCallback onCatat;

  const _CekMoodCard({
    required this.onCatat,
  });

  @override
  State<_CekMoodCard> createState() =>
      _CekMoodCardState();
}

class _CekMoodCardState extends State<_CekMoodCard> {
  int? _pilih;

  void _simpan() {
    final pilih = _pilih;
    if (pilih == null) return;

    final err = appStore.addMood(
      tingkat: pilih,
      catatan: '',
    );

    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }

    setState(() => _pilih = null);
    tampilkanPesan(context, 'Mood hari ini tersimpan');
  }

  Widget _tile(int tingkat) {
    final terpilih = _pilih == tingkat;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => setState(() => _pilih = tingkat),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 2,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: terpilih
                ? AppColors.blue
                : AppColors.tintSoft,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: terpilih
                  ? AppColors.blue
                  : AppColors.border.withAlpha(150),
              width: terpilih ? 1.5 : 1,
            ),
            boxShadow: terpilih
                ? const [
                    BoxShadow(
                      color: Color(0x292162D5),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 38,
                height: 38,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, 3),
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: 3,
                          sigmaY: 3,
                        ),
                        child: ColorFiltered(
                          colorFilter:
                              const ColorFilter.mode(
                            Color(0x66000000),
                            BlendMode.srcATop,
                          ),
                          child: Image.asset(
                            homeMoodImages[tingkat],
                            width: 34,
                            height: 34,
                          ),
                        ),
                      ),
                    ),
                    Image.asset(
                      homeMoodImages[tingkat],
                      width: 34,
                      height: 34,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  homeMoodLabels[tingkat],
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: terpilih
                        ? AppColors.white
                        : AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pilih = _pilih;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IkonBulat(
                icon: Icons.favorite_rounded,
                warna: const Color(0xFFFFCDD2),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Cek Mood Harian',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  appStore.sudahMoodHariIni
                      ? 'Sudah dicatat'
                      : '1x Sehari',
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const Text(
            'Sentuh ekspresi yang paling menggambarkan suasana hatimu:',
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 1; i <= 5; i++) ...[
                Expanded(child: _tile(i)),
                if (i < 5) const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  pilih == null
                      ? 'Belum ada yang dipilih'
                      : 'Terpilih: ${homeMoodLabels[pilih]}',
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 13,
                  ),
                ),
              ),
              SizedBox(
                width: 130,
                child: pilih == null
                    ? OutlinedButton(
                        onPressed: widget.onCatat,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppColors.border,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Buka Mood',
                          style: TextStyle(
                            color: AppColors.textDark,
                          ),
                        ),
                      )
                    : GradientButton(
                        label: 'Catat Mood',
                        onPressed: _simpan,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu pesan hari ini dengan tombol latihan napas.
class _KartuRefleksi extends StatelessWidget {
  final String teks;
  final VoidCallback onNapas;

  const _KartuRefleksi({
    required this.teks,
    required this.onNapas,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.tintSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.wb_sunny_outlined,
              color: AppColors.blue,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pesan hari ini',
                  style: TextStyle(
                    color: AppColors.blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  teks,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: onNapas,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.air_rounded,
                          size: 15,
                          color: AppColors.blue,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Coba latihan napas 3 detik',
                          style: TextStyle(
                            color: AppColors.blue,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IkonBulat extends StatelessWidget {
  final IconData icon;
  final Color warna;

  const _IkonBulat({
    required this.icon,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: warna.withAlpha(90),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: const Color(0xFFE53935),
        size: 20,
      ),
    );
  }
}

class _PengingatMood extends StatelessWidget {
  final VoidCallback onTap;

  const _PengingatMood({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.tintSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.blue,
              size: 19,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'Kamu belum mencatat mood hari ini',
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textGrey,
          ),
        ],
      ),
    );
  }
}

/// Tren mood 7 hari terakhir.
class _TrenMingguanCard extends StatelessWidget {
  final List<double?> data;

  const _TrenMingguanCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final nilaiMingguan =
        data.length >= 7
            ? data.sublist(data.length - 7)
            : data;

    final terisi =
        nilaiMingguan.whereType<double>().toList();

    final rata = terisi.isEmpty
        ? null
        : terisi.reduce((a, b) => a + b) / terisi.length;

    final hariIni = DateTime.now();
    final jumlahHari = terisi.length;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tren Mood Mingguan',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              if (rata != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tintSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Rata-rata ${rata.toStringAsFixed(1)}',
                    style: const TextStyle(
                      color: AppColors.blueDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            jumlahHari == 0
                ? 'Catat mood untuk mulai melihat pola perasaanmu.'
                : '$jumlahHari dari 7 hari memiliki catatan mood',
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 15),
          if (terisi.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 15,
              ),
              decoration: BoxDecoration(
                color: AppColors.tintSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.insights_outlined,
                    color: AppColors.blue,
                    size: 21,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Belum ada data minggu ini. Mulai dengan mencatat suasana hatimu hari ini.',
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                        ),
                        child: Column(
                          mainAxisAlignment:
                              MainAxisAlignment.end,
                          children: [
                            if (i < nilaiMingguan.length &&
                                nilaiMingguan[i] != null)
                              Text(
                                nilaiMingguan[i]!
                                    .toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            else
                              const SizedBox(height: 12),
                            const SizedBox(height: 4),
                            Container(
                              width: 22,
                              height: i < nilaiMingguan.length &&
                                      nilaiMingguan[i] != null
                                  ? 12 +
                                      (nilaiMingguan[i]! / 5) * 58
                                  : 4,
                              decoration: BoxDecoration(
                                gradient: i < nilaiMingguan.length &&
                                        nilaiMingguan[i] != null
                                    ? LinearGradient(
                                        begin:
                                            Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: nilaiMingguan[i]! >=
                                                3.5
                                            ? [
                                                AppColors.blue,
                                                const Color(
                                                  0xFF79A9F2,
                                                ),
                                              ]
                                            : [
                                                AppColors.tintStrong,
                                                AppColors.tint,
                                              ],
                                      )
                                    : null,
                                color: i < nilaiMingguan.length &&
                                        nilaiMingguan[i] != null
                                    ? null
                                    : AppColors.border,
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hariNama[
                                hariIni
                                        .subtract(
                                          Duration(
                                            days: 6 - i,
                                          ),
                                        )
                                        .weekday -
                                    1
                              ].substring(0, 3),
                              style: TextStyle(
                                fontSize: 9,
                                color: i == 6
                                    ? AppColors.blueDark
                                    : AppColors.textGrey,
                                fontWeight: i == 6
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu kategori akses cepat.
class _KategoriAkses extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;

  const _KategoriAkses({
    required this.icon,
    required this.label,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: sub,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 2,
              vertical: 5,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.blue,
                        AppColors.blueDark,
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x262162D5),
                        blurRadius: 9,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.white,
                    size: 23,
                  ),
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BantuanCard extends StatelessWidget {
  final VoidCallback onTap;

  const _BantuanCard({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8E7),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: AppColors.danger,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bantuan & Rujukan',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Darurat? Hubungi 112. Kontak konseling tersedia di sini.',
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textGrey,
          ),
        ],
      ),
    );
  }
}
