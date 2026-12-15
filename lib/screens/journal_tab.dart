import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/content.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';

/// Tab Jurnal Pribadi: cari, filter kategori, inspirasi menulis, dan daftar jurnal.
class JournalTab extends StatefulWidget {
  const JournalTab({super.key});

  @override
  State<JournalTab> createState() => _JournalTabState();
}

class _JournalTabState extends State<JournalTab> {
  final _cari = TextEditingController();
  String _kata = '';
  String _filter = 'Semua';

  static const _filters = ['Semua', 'Kuliah & Skripsi', 'Refleksi Diri'];

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _bukaForm({String? prompt}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _JournalForm(prompt: prompt),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appStore,
      builder: (context, _) {
        final semua = appStore.myJournals;
        final list = semua.where((j) {
          final cocokFilter = _filter == 'Semua' || j.kategori == _filter;
          final cocokKata = _kata.isEmpty ||
              j.judul.toLowerCase().contains(_kata) ||
              j.isi.toLowerCase().contains(_kata);
          return cocokFilter && cocokKata;
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline, color: AppColors.textGrey, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ruang privat. Catatan jurnal hanya dapat kamu baca, tidak dapat diakses siapa pun termasuk admin.',
                      style: TextStyle(color: AppColors.textGrey, fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jurnal Pribadi',
                        style: TextStyle(color: AppColors.textDark, fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Tuangkan pikiran tanpa beban penghakiman.',
                        style: TextStyle(color: AppColors.textGrey, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () => _bukaForm(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tulis Jurnal'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _cari,
              onChanged: (v) => setState(() => _kata = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Cari catatan jurnalmu...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _kata.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _cari.clear();
                          setState(() => _kata = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final f = _filters[i];
                  final terpilih = _filter == f;
                  return ChoiceChip(
                    label: Text(f),
                    selected: terpilih,
                    showCheckmark: false,
                    selectedColor: AppColors.blue,
                    backgroundColor: AppColors.white,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: terpilih ? AppColors.white : AppColors.textDark,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _filter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            const _TulisHariIni(),
            const SizedBox(height: 16),
            if (semua.isEmpty)
              const EmptyState(
                icon: Icons.edit_note_outlined,
                judul: 'Belum ada jurnal',
                sub: 'Mulai menulis pikiran dan perasaanmu. Hanya kamu yang bisa membacanya.',
              )
            else if (list.isEmpty)
              const EmptyState(
                icon: Icons.search_off,
                judul: 'Tidak ditemukan',
                sub: 'Coba kata kunci atau filter lain.',
              )
            else
              for (final j in list) _JournalTile(entry: j),
          ],
        );
      },
    );
  }
}

/// Kartu tulis cepat "Tulis Hari Ini": simpan jurnal langsung tanpa membuka form.
class _TulisHariIni extends StatefulWidget {
  const _TulisHariIni();

  @override
  State<_TulisHariIni> createState() => _TulisHariIniState();
}

class _TulisHariIniState extends State<_TulisHariIni> {
  final _isi = TextEditingController();

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  void _simpan() {
    final err = appStore.addJournal(judul: 'Catatan Hari Ini', isi: _isi.text, kategori: 'Refleksi Diri');
    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }
    _isi.clear();
    FocusScope.of(context).unfocus();
    tampilkanPesan(context, 'Jurnal tersimpan');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.tintSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('📝', style: TextStyle(fontSize: 16)),
              SizedBox(width: 8),
              Text(
                'Tulis Hari Ini',
                style: TextStyle(color: AppColors.textDark, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _isi,
            maxLines: 5,
            minLines: 4,
            decoration: InputDecoration(
              hintText: 'Apa yang kamu rasakan hari ini?\nCeritakan semuanya di sini....',
              hintStyle: const TextStyle(color: AppColors.textGrey, height: 1.4),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blue,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: _simpan,
              icon: const Icon(Icons.bookmark_outline, size: 18),
              label: const Text('Simpan Journal', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _JournalTile extends StatelessWidget {
  final JournalEntry entry;

  const _JournalTile({required this.entry});

  String _waktu(DateTime t) {
    final jam = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return '${t.day} ${_bulan(t.month)} ${t.year}, $jam';
  }

  String _bulan(int m) {
    const b = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return b[m - 1];
  }

  Future<void> _hapus(BuildContext context) async {
    final ok = await konfirmasi(context, 'Hapus jurnal "${entry.judul}"?');
    if (!ok) return;
    appStore.deleteJournal(entry.id);
    if (context.mounted) tampilkanPesan(context, 'Jurnal dihapus');
  }

  void _lihat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Tag(text: entry.kategori),
            const SizedBox(height: 10),
            Text(
              entry.judul,
              style: const TextStyle(color: AppColors.textDark, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(_waktu(entry.waktu), style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  entry.isi,
                  style: const TextStyle(color: AppColors.textDark, fontSize: 15, height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _hapus(context);
                  },
                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                  label: const Text('Hapus', style: TextStyle(color: AppColors.danger)),
                ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.blue),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cuplikan = entry.isi.replaceAll('\n', ' ');
    return AppCard(
      onTap: () => _lihat(context),
      padding: const EdgeInsets.fromLTRB(16, 14, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textGrey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _waktu(entry.waktu),
                  style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: AppColors.textGrey),
                onSelected: (v) {
                  if (v == 'hapus') _hapus(context);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Tag(text: entry.kategori, warna: AppColors.blue),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            entry.judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w800, fontSize: 17, height: 1.3),
          ),
          const SizedBox(height: 6),
          Text(
            cuplikan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textGrey, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color warna;

  const _Tag({required this.text, this.warna = AppColors.blue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: warna.withAlpha(90), borderRadius: BorderRadius.circular(12)),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.textDark, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _JournalForm extends StatefulWidget {
  final String? prompt;

  const _JournalForm({this.prompt});

  @override
  State<_JournalForm> createState() => _JournalFormState();
}

class _JournalFormState extends State<_JournalForm> {
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  String _kategori = kategoriJurnal[1];

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  void _simpan() {
    final err = appStore.addJournal(judul: _judul.text, isi: _isi.text, kategori: _kategori);
    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Jurnal tersimpan')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tulis jurnal',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
            ),
            if (widget.prompt != null) ...[
              const SizedBox(height: 6),
              Text(
                widget.prompt!,
                style: const TextStyle(color: AppColors.textGrey),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in kategoriJurnal)
                  ChoiceChip(
                    label: Text(k),
                    selected: _kategori == k,
                    showCheckmark: false,
                    selectedColor: AppColors.blue,
                    backgroundColor: AppColors.white,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: _kategori == k ? AppColors.white : AppColors.textDark,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _kategori = k),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _judul,
              decoration: const InputDecoration(labelText: 'Judul (opsional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _isi,
              maxLines: 7,
              decoration: const InputDecoration(labelText: 'Isi jurnal', alignLabelWithHint: true),
            ),
            const SizedBox(height: 16),
            GradientButton(label: 'Simpan', onPressed: _simpan),
          ],
        ),
      ),
    );
  }
}