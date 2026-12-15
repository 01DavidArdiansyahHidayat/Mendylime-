import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'help_screen.dart';
import 'notification_screen.dart';

/// Tab Profil: identitas, jejak bulan ini, akun, notifikasi dan pengingat, privasi, dan keluar.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _kebijakan(BuildContext context, String judul, String isi) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Text(isi, style: const TextStyle(color: AppColors.textDark, height: 1.5)),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))],
      ),
    );
  }

  void _editInformasi(BuildContext context, String nama, String prodi) {
    showDialog(
      context: context,
      builder: (_) => _EditProfilDialog(nama: nama, prodi: prodi),
    );
  }

  void _ubahSandi(BuildContext context) {
    showDialog(context: context, builder: (_) => const _UbahSandiDialog());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appStore,
      builder: (context, _) {
        final user = appStore.currentUser;
        if (user == null) {
          return const Center(child: Text('Kamu belum masuk.'));
        }
        final inisial = user.nama.trim().isEmpty ? '?' : user.nama.trim()[0].toUpperCase();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.tintStrong,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 4),
                    ),
                    child: Text(
                      inisial,
                      style: const TextStyle(color: AppColors.textDark, fontSize: 36, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          user.nama,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, size: 18, color: AppColors.blue),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mahasiswa, ${user.programStudi}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
                  ),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.tint,
                        foregroundColor: AppColors.textDark,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _editInformasi(context, user.nama, user.programStudi),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit Profil Mahasiswa', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle('Jejak ruang tenang bulan ini'),
            Row(
              children: [
                _Statistik(nilai: appStore.hariJurnalBulanIni, label: 'Hari jurnal aktif', ikon: Icons.edit_note_outlined),
                const SizedBox(width: 10),
                _Statistik(nilai: appStore.moodBulanIni, label: 'Catatan mood', ikon: Icons.sentiment_satisfied_alt),
                const SizedBox(width: 10),
                _Statistik(nilai: appStore.sesiRelaksasiBulanIni, label: 'Sesi relaksasi', ikon: Icons.self_improvement),
              ],
            ),
            const SectionTitle('Akun & kampus'),
            _Menu(
              icon: Icons.badge_outlined,
              teks: 'Informasi pribadi & universitas',
              sub: '${user.programStudi}, ${user.email}',
              onTap: () => _editInformasi(context, user.nama, user.programStudi),
            ),
            _Menu(
              icon: Icons.lock_reset_outlined,
              teks: 'Ubah kata sandi',
              sub: 'Minimal 6 karakter',
              onTap: () => _ubahSandi(context),
            ),
            const SectionTitle('Notifikasi & pengingat'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.blue,
                title: const Text(
                  'Check-in mood harian',
                  style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Pengingat di beranda jika belum mencatat mood',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 12),
                ),
                value: appStore.pengingatMood,
                onChanged: (v) => appStore.setPengingatMood(v),
              ),
            ),
            _Menu(
              icon: Icons.notifications_none_rounded,
              teks: 'Pusat notifikasi',
              sub: 'Pengingat dan pengumuman',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationScreen()),
              ),
            ),
            const SectionTitle('Privasi & bantuan'),
            const NoticeBox(
              icon: Icons.lock_outline,
              text: 'Mood, jurnal, dan hasil skrinimu hanya dapat kamu lihat. Admin tidak membaca isinya.',
            ),
            _Menu(
              icon: Icons.support_agent,
              teks: 'Pusat bantuan',
              sub: 'Kontak darurat dan konseling',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen())),
            ),
            _Menu(
              icon: Icons.shield_outlined,
              teks: 'Kebijakan privasi',
              sub: 'Bagaimana datamu disimpan',
              onTap: () => _kebijakan(
                context,
                'Kebijakan privasi',
                'Data mood, jurnal, dan hasil skrining disimpan di perangkat ini. Password disimpan dalam bentuk hash. '
                    'Admin hanya melihat angka agregat dan data akun, tidak isi pribadi.',
              ),
            ),
            _Menu(
              icon: Icons.description_outlined,
              teks: 'Syarat & ketentuan',
              sub: 'Batasan penggunaan aplikasi',
              onTap: () => _kebijakan(
                context,
                'Syarat & ketentuan',
                'Mendylime adalah pendamping awal kesehatan mental dan bukan pengganti psikolog atau dokter. '
                    'Hasil skrining bukan diagnosis. Teman Cerita AI tidak memberi diagnosis atau resep obat. '
                    'Jika kamu dalam bahaya, hubungi 112.',
              ),
            ),
            _Menu(
              icon: Icons.delete_sweep_outlined,
              teks: 'Hapus data pribadi',
              sub: 'Akunmu tetap ada',
              onTap: () async {
                final ok = await konfirmasi(context, 'Semua mood, jurnal, dan hasil skriningmu akan dihapus. Akunmu tetap ada. Lanjutkan?');
                if (!ok) return;
                appStore.hapusDataPribadi();
                if (context.mounted) tampilkanPesan(context, 'Data pribadi dihapus');
              },
            ),
            _Menu(
              icon: Icons.person_remove_outlined,
              teks: 'Hapus akun',
              sub: 'Permanen, termasuk semua data',
              warna: AppColors.danger,
              onTap: () async {
                final ok = await konfirmasi(context, 'Akun dan seluruh datamu akan dihapus permanen. Lanjutkan?');
                if (!ok) return;
                appStore.hapusAkun();
                if (context.mounted) keLogin(context);
              },
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                side: const BorderSide(color: AppColors.danger),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () {
                appStore.logout();
                keLogin(context);
              },
              icon: const Icon(Icons.logout, color: AppColors.danger),
              label: const Text(
                'Keluar akun',
                style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Statistik extends StatelessWidget {
  final int nilai;
  final String label;
  final IconData ikon;

  const _Statistik({required this.nilai, required this.label, required this.ikon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.tint, shape: BoxShape.circle),
              child: Icon(ikon, size: 18, color: AppColors.textDark),
            ),
            const SizedBox(height: 8),
            Text(
              '$nilai',
              style: const TextStyle(color: AppColors.textDark, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  final IconData icon;
  final String teks;
  final String sub;
  final VoidCallback onTap;
  final Color warna;

  const _Menu({
    required this.icon,
    required this.teks,
    required this.sub,
    required this.onTap,
    this.warna = AppColors.blue,
  });

  @override
  Widget build(BuildContext context) {
    final merah = warna == AppColors.danger;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (merah ? AppColors.danger : AppColors.blue).withAlpha(90),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: merah ? AppColors.danger : AppColors.textDark, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teks,
                  style: TextStyle(
                    color: merah ? AppColors.danger : AppColors.textDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textGrey),
        ],
      ),
    );
  }
}

class _EditProfilDialog extends StatefulWidget {
  final String nama;
  final String prodi;

  const _EditProfilDialog({required this.nama, required this.prodi});

  @override
  State<_EditProfilDialog> createState() => _EditProfilDialogState();
}

class _EditProfilDialogState extends State<_EditProfilDialog> {
  late final TextEditingController _nama = TextEditingController(text: widget.nama);
  late final TextEditingController _prodi = TextEditingController(text: widget.prodi);

  @override
  void dispose() {
    _nama.dispose();
    _prodi.dispose();
    super.dispose();
  }

  void _simpan() {
    final user = appStore.currentUser;
    final err = appStore.updateProfile(
      nama: _nama.text,
      programStudi: _prodi.text,
      passwordBaru: null,
    );
    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(content: Text(user == null ? 'Profil diperbarui' : 'Profil diperbarui')));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Informasi pribadi', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nama, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 12),
            TextField(controller: _prodi, decoration: const InputDecoration(labelText: 'Program studi')),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal', style: TextStyle(color: AppColors.textGrey)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.blue),
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _UbahSandiDialog extends StatefulWidget {
  const _UbahSandiDialog();

  @override
  State<_UbahSandiDialog> createState() => _UbahSandiDialogState();
}

class _UbahSandiDialogState extends State<_UbahSandiDialog> {
  final _sandi = TextEditingController();
  final _ulang = TextEditingController();
  String? _errSandi;
  String? _errUlang;

  @override
  void dispose() {
    _sandi.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final sandi = _sandi.text;
    final ulang = _ulang.text;

    // Cek kolom kata sandi baru: wajib diisi dan minimal 6 karakter.
    String? errSandi;
    if (sandi.isEmpty) {
      errSandi = 'Kata sandi harus diisi';
    } else {
      errSandi = validatePassword(sandi);
    }

    // Cek kolom ulang: wajib diisi, lalu harus sama dengan kata sandi baru.
    String? errUlang;
    if (ulang.isEmpty) {
      errUlang = 'Ulangi kata sandi harus diisi';
    } else if (errSandi == null && sandi != ulang) {
      errUlang = 'Kata sandi tidak sama';
    }

    if (errSandi != null || errUlang != null) {
      setState(() {
        _errSandi = errSandi;
        _errUlang = errUlang;
      });
      return;
    }

    final user = appStore.currentUser;
    if (user == null) return;

    final err = await appStore.updateFirebasePassword(sandi);

    if (err != null) {
      setState(() {
        _errSandi = err;
      });
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Kata sandi diperbarui')));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah kata sandi', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _sandi,
              obscureText: true,
              onChanged: (_) {
                if (_errSandi != null) setState(() => _errSandi = null);
              },
              decoration: InputDecoration(
                labelText: 'Kata sandi baru',
                errorText: _errSandi,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ulang,
              obscureText: true,
              onChanged: (_) {
                if (_errUlang != null) setState(() => _errUlang = null);
              },
              decoration: InputDecoration(
                labelText: 'Ulangi kata sandi baru',
                errorText: _errUlang,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal', style: TextStyle(color: AppColors.textGrey)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.blue),
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
