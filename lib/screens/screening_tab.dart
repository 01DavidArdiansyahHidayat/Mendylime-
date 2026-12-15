import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/content.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';
import 'help_screen.dart';

/// Tab Skrining: penjelasan dan disclaimer (UC-06, UC-23), pertanyaan satu per satu,
/// pemeriksaan kelengkapan, hasil dengan saran (UC-07, UC-24), dan arahan darurat (UC-25).
class ScreeningTab extends StatefulWidget {
  const ScreeningTab({super.key});

  @override
  State<ScreeningTab> createState() => _ScreeningTabState();
}

enum _Tahap { pengantar, pertanyaan, hasil }

class _ScreeningTabState extends State<ScreeningTab> {
  _Tahap _tahap = _Tahap.pengantar;
  int _langkah = 0;
  List<int?> _jawaban = List<int?>.filled(screeningQuestions.length, null);
  ScreeningResult? _hasil;

  void _mulai() {
    setState(() {
      _tahap = _Tahap.pertanyaan;
      _langkah = 0;
      _jawaban = List<int?>.filled(screeningQuestions.length, null);
    });
  }

  void _pilih(int opsi) {
    setState(() => _jawaban[_langkah] = opsi);
  }

  void _lanjut() {
    if (_jawaban[_langkah] == null) return;
    if (_langkah < screeningQuestions.length - 1) {
      setState(() => _langkah++);
      return;
    }
    _kirim();
  }

  void _kirim() {
    // Pemeriksaan kelengkapan (UC-24): arahkan ke pertanyaan pertama yang belum dijawab.
    final kosong = _jawaban.indexWhere((e) => e == null);
    if (kosong >= 0) {
      setState(() => _langkah = kosong);
      tampilkanPesan(context, 'Jawaban belum lengkap. Lengkapi pertanyaan nomor ${kosong + 1}.');
      return;
    }
    final hasil = appStore.addScreening(_jawaban.map((e) => e!).toList());
    setState(() {
      _hasil = hasil;
      _tahap = _Tahap.hasil;
    });
  }

  void _selesai() {
    setState(() {
      _tahap = _Tahap.pengantar;
      _langkah = 0;
      _hasil = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_tahap) {
      case _Tahap.pengantar:
        return _pengantar();
      case _Tahap.pertanyaan:
        return _pertanyaan();
      case _Tahap.hasil:
        final hasil = _hasil;
        return hasil == null ? _pengantar() : _tampilHasil(hasil);
    }
  }

  Widget _pengantar() {
    return ListenableBuilder(
      listenable: appStore,
      builder: (context, _) {
        final riwayat = appStore.mySkrining;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: AppColors.tintSoft, shape: BoxShape.circle),
                    child: const Icon(Icons.assignment_outlined, color: AppColors.textDark),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Skrining awal',
                    style: TextStyle(color: AppColors.textDark, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ada ${screeningQuestions.length} pertanyaan singkat tentang dua minggu terakhirmu. '
                    'Jawab sesuai keadaanmu yang sebenarnya.',
                    style: TextStyle(color: AppColors.textGrey, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  const NoticeBox(
                    text: 'Hasil skrining ini bukan diagnosis. Hanya tenaga profesional yang dapat '
                        'menentukan kondisi kesehatan jiwa.',
                  ),
                  const SizedBox(height: 4),
                  GradientButton(label: 'Mulai skrining', onPressed: _mulai),
                ],
              ),
            ),
            if (riwayat.isNotEmpty) ...[
              const SectionTitle('Riwayat skrining'),
              for (final r in riwayat)
                AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.levelColor(r.level),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tingkat ${r.level}',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textDark),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatWaktu(r.waktu),
                              style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Skor ${r.skor}',
                        style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _pertanyaan() {
    final jumlah = screeningQuestions.length;
    final pilihan = _jawaban[_langkah];
    final terjawab = _jawaban.where((e) => e != null).length;
    final terakhir = _langkah == jumlah - 1;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Pertanyaan ${_langkah + 1} dari $jumlah',
                    style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(
                    '$terjawab terjawab',
                    style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_langkah + 1) / jumlah,
                  minHeight: 6,
                  color: AppColors.blue,
                  backgroundColor: AppColors.border,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            children: [
              Text(
                screeningQuestions[_langkah],
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              for (var o = 0; o < screeningOptions.length; o++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _pilih(o),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: pilihan == o ? AppColors.tintSoft : AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: pilihan == o ? AppColors.blue : AppColors.border,
                          width: pilihan == o ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            pilihan == o ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: pilihan == o ? AppColors.blue : AppColors.textGrey,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            screeningOptions[o],
                            style: TextStyle(
                              color: AppColors.textDark,
                              fontSize: 15,
                              fontWeight: pilihan == o ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: [
              if (_langkah > 0)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  onPressed: () => setState(() => _langkah--),
                  child: const Text('Kembali', style: TextStyle(color: AppColors.textDark)),
                ),
              if (_langkah > 0) const SizedBox(width: 12),
              Expanded(
                child: GradientButton(
                  label: terakhir ? 'Lihat hasil' : 'Lanjut',
                  onPressed: pilihan == null ? null : _lanjut,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tampilHasil(ScreeningResult hasil) {
    final warna = AppColors.levelColor(hasil.level);
    final saran = switch (hasil.level) {
      'Rendah' => 'Kondisimu tampak baik. Tetap jaga pola tidur dan aktivitas, serta catat mood secara rutin.',
      'Sedang' => 'Ada beberapa tanda yang perlu diperhatikan. Coba baca artikel edukasi dan berbicara dengan orang terpercaya atau konselor kampus.',
      _ => 'Ada beberapa tanda yang cukup berat. Sebaiknya segera berkonsultasi dengan psikolog atau layanan konseling.',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        AppCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: warna.withAlpha(40),
                  border: Border.all(color: warna, width: 3),
                ),
                child: Text(
                  '${hasil.skor}',
                  style: TextStyle(color: warna, fontSize: 32, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Tingkat ${hasil.level}',
                style: TextStyle(color: warna, fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                'Skor ${hasil.skor} dari ${screeningQuestions.length * 3}',
                style: const TextStyle(color: AppColors.textGrey),
              ),
              const SizedBox(height: 14),
              Text(
                saran,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textDark, height: 1.5),
              ),
            ],
          ),
        ),
        if (hasil.darurat)
          NoticeBox(
            icon: Icons.warning_amber_rounded,
            color: AppColors.danger.withAlpha(28),
            iconColor: AppColors.danger,
            text: 'Jika kamu merasa tidak aman atau berpikir untuk menyakiti diri sendiri, '
                'segera hubungi 112 atau SEJIWA di 119 ext 8.',
          ),
        const NoticeBox(
          text: 'Hasil ini bukan diagnosis. Untuk kepastian kondisimu, konsultasikan dengan '
              'psikolog atau dokter.',
        ),
        const SizedBox(height: 4),
        GradientButton(
          label: 'Lihat bantuan dan rujukan',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HelpScreen()),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: _selesai,
            child: const Text('Selesai', style: TextStyle(color: AppColors.textGrey)),
          ),
        ),
      ],
    );
  }
}
