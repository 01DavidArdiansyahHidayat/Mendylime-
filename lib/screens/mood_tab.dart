
import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/content.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';

class MoodTab extends StatefulWidget {
  const MoodTab({super.key});

  @override
  State<MoodTab> createState() => _MoodTabState();
}

class _MoodTabState extends State<MoodTab> {
  int? _tingkat;
  final List<String> _faktor = [];
  final TextEditingController _catatan = TextEditingController();

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  // =====================================================
  // SIMPAN MOOD BARU
  // =====================================================

  void _simpan() {
    if (_tingkat == null) {
      tampilkanPesan(context, 'Pilih mood terlebih dahulu');
      return;
    }

    final err = appStore.addMood(
      tingkat: _tingkat!,
      catatan: _catatan.text,
      faktor: _faktor,
    );

    if (err != null) {
      tampilkanPesan(context, err);
      return;
    }

    setState(() {
      _tingkat = null;
      _faktor.clear();
      _catatan.clear();
    });

    tampilkanPesan(context, 'Mood berhasil disimpan');
  }

  // =====================================================
  // EDIT MOOD
  // =====================================================

  void _editMood(MoodEntry mood) {
    int tingkat = mood.tingkat;
    final faktor = List<String>.from(mood.faktor);
    final controller = TextEditingController(text: mood.catatan);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Edit Catatan Mood',
                style: TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Bagaimana perasaanmu?',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        for (int i = 1; i <= 5; i++)
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setDialogState(() {
                                  tingkat = i;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(
                                  milliseconds: 180,
                                ),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: tingkat == i
                                      ? AppColors.blue
                                      : AppColors.tint,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      trackerIcons[i],
                                      style: const TextStyle(
                                        fontSize: 22,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      trackerLabels[i],
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: tingkat == i
                                            ? AppColors.white
                                            : AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Faktor pemicu mood',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in faktorPemicu)
                          FilterChip(
                            label: Text(f),
                            selected: faktor.contains(f),
                            showCheckmark: false,
                            selectedColor:
                                AppColors.blue.withAlpha(60),
                            onSelected: (selected) {
                              setDialogState(() {
                                if (selected) {
                                  faktor.add(f);
                                } else {
                                  faktor.remove(f);
                                }
                              });
                            },
                          ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Catatan',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextField(
                      controller: controller,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: 'Tulis catatan mood kamu...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    controller.dispose();
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: AppColors.white,
                  ),
                  onPressed: () {
                    final err = appStore.updateMood(
                      moodId: mood.id,
                      tingkat: tingkat,
                      catatan: controller.text,
                      faktor: faktor,
                    );

                    if (err != null) {
                      tampilkanPesan(context, err);
                      return;
                    }

                    controller.dispose();
                    Navigator.pop(dialogContext);

                    tampilkanPesan(
                      context,
                      'Catatan mood berhasil diperbarui',
                    );
                  },
                  child: const Text('Simpan Perubahan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =====================================================
  // HAPUS MOOD
  // =====================================================

  void _hapusMood(MoodEntry mood) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Hapus Catatan Mood?',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: const Text(
            'Catatan mood ini akan dihapus secara permanen. '
            'Kamu tidak dapat mengembalikannya setelah dihapus.',
            style: TextStyle(
              color: AppColors.textGrey,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                appStore.deleteMood(mood.id);
                Navigator.pop(dialogContext);

                tampilkanPesan(
                  context,
                  'Catatan mood berhasil dihapus',
                );
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  // =====================================================
  // STRIP TUJUH HARI
  // =====================================================

  Widget _stripHari() {
    final sekarang = DateTime.now();

    final sudahAda = appStore.myMoods
        .map(
          (m) => DateTime(
            m.waktu.year,
            m.waktu.month,
            m.waktu.day,
          ),
        )
        .toSet();

    return Row(
      children: [
        for (var i = 6; i >= 0; i--)
          Expanded(
            child: Builder(
              builder: (_) {
                final hari = sekarang.subtract(
                  Duration(days: i),
                );

                final tanggal = DateTime(
                  hari.year,
                  hari.month,
                  hari.day,
                );

                final hariIni = i == 0;
                final punya = sudahAda.contains(tanggal);

                return Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 3,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: hariIni
                        ? AppColors.blue
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        hariNama[hari.weekday - 1]
                            .substring(0, 3),
                        style: TextStyle(
                          fontSize: 11,
                          color: hariIni
                              ? AppColors.white
                              : AppColors.textGrey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${hari.day}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: hariIni
                              ? AppColors.white
                              : AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: punya
                              ? (hariIni
                                  ? AppColors.white
                                  : AppColors.blue)
                              : AppColors.border,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  // =====================================================
  // PILIHAN MOOD
  // =====================================================

  Widget _pilihanMood(int i) {
    final terpilih = _tingkat == i;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _tingkat = i;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: terpilih
                ? AppColors.blue
                : AppColors.tint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text(
                trackerIcons[i],
                style: const TextStyle(fontSize: 26),
              ),
              const SizedBox(height: 6),
              Text(
                trackerLabels[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: terpilih
                      ? AppColors.white
                      : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // CHIP FAKTOR
  // =====================================================

  Widget _chipFaktor(String label) {
    final terpilih = _faktor.contains(label);

    return FilterChip(
      label: Text(label),
      selected: terpilih,
      showCheckmark: false,
      selectedColor: AppColors.blue.withAlpha(60),
      backgroundColor: AppColors.white,
      side: const BorderSide(
        color: AppColors.border,
      ),
      labelStyle: TextStyle(
        color: AppColors.textDark,
        fontWeight: terpilih
            ? FontWeight.w700
            : FontWeight.w500,
      ),
      onSelected: (v) {
        setState(() {
          if (v) {
            _faktor.add(label);
          } else {
            _faktor.remove(label);
          }
        });
      },
    );
  }

  // =====================================================
  // FORM CATAT MOOD
  // =====================================================

  Widget _formCatat() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _ikonBulat(Icons.favorite_border),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Bagaimana perasaanmu sekarang?',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          const Padding(
            padding: EdgeInsets.only(left: 50),
            child: Text(
              'Catat ritme energimu hari ini',
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                _pilihanMood(i),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              const Icon(
                Icons.sell_outlined,
                size: 18,
                color: AppColors.textGrey,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Faktor pemicu mood',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Text(
                'Pilih yang relevan',
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in faktorPemicu)
                _chipFaktor(f),
            ],
          ),

          const SizedBox(height: 16),

          TextField(
            controller: _catatan,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText:
                  'Apa yang membuatmu merasa seperti ini? '
                  '(Opsional, catatan ini hanya untukmu)',
              hintMaxLines: 2,
              alignLabelWithHint: true,
              counterText: '',
            ),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: const [
              Icon(
                Icons.lock_outline,
                size: 13,
                color: AppColors.textGrey,
              ),
              SizedBox(width: 4),
              Text(
                'Privat',
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          GradientButton(
            label: 'Simpan Mood',
            onPressed: _tingkat == null ? null : _simpan,
          ),
        ],
      ),
    );
  }

  Widget _ikonBulat(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.tint,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: AppColors.textDark,
        size: 20,
      ),
    );
  }

  // =====================================================
  // KARTU RIWAYAT MOOD
  // =====================================================

  Widget _kartuRiwayat(MoodEntry m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trackerIcons[m.tingkat],
            style: const TextStyle(fontSize: 26),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trackerLabels[m.tingkat],
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),

                if (m.faktor.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    m.faktor.join(', '),
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 12,
                    ),
                  ),
                ],

                if (m.catatan.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    m.catatan,
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      height: 1.3,
                    ),
                  ),
                ],

                const SizedBox(height: 5),

                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 12,
                      color: AppColors.textGrey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${m.waktu.hour.toString().padLeft(2, '0')}:'
                      '${m.waktu.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          PopupMenuButton<String>(
            tooltip: 'Kelola catatan',
            icon: const Icon(
              Icons.more_vert,
              color: AppColors.textGrey,
            ),
            onSelected: (value) {
              if (value == 'edit') {
                _editMood(m);
              } else if (value == 'hapus') {
                _hapusMood(m);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 19,
                    ),
                    SizedBox(width: 10),
                    Text('Edit catatan'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'hapus',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 19,
                      color: Colors.red,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Hapus catatan',
                      style: TextStyle(
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =====================================================
  // RIWAYAT DIKELOMPOKKAN BERDASARKAN HARI
  // =====================================================

  List<Widget> _riwayatPerHari(List<MoodEntry> list) {
    final widgets = <Widget>[];
    DateTime? hariAkhir;

    for (final m in list) {
      final hari = DateTime(
        m.waktu.year,
        m.waktu.month,
        m.waktu.day,
      );

      if (hariAkhir == null || hari != hariAkhir) {
        hariAkhir = hari;

        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              top: 10,
              bottom: 8,
            ),
            child: Text(
              sameDay(hari, DateTime.now())
                  ? 'Hari ini'
                  : tanggalIndonesia(hari),
              style: const TextStyle(
                color: AppColors.textGrey,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        );
      }

      widgets.add(_kartuRiwayat(m));
    }

    return widgets;
  }

  // =====================================================
  // TAMPILAN UTAMA
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appStore,
      builder: (context, _) {
        final riwayat = appStore.myMoods;

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            20,
            4,
            20,
            28,
          ),
          children: [
            const Text(
              'Mood Tracker',
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 4),

            const Text(
              'Kenali pola emosimu setiap hari tanpa menghakimi. '
              'Semua perasaanmu valid di sini.',
              style: TextStyle(
                color: AppColors.textGrey,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 16),

            _stripHari(),

            const SizedBox(height: 16),

            _formCatat(),

            const SectionTitle('Riwayat mood'),

            if (riwayat.isEmpty)
              const EmptyState(
                icon: Icons.sentiment_satisfied_alt,
                judul: 'Belum ada catatan mood',
                sub:
                    'Pilih perasaanmu di atas, lalu simpan. '
                    'Riwayat akan muncul di sini.',
              )
            else
              ..._riwayatPerHari(riwayat),
          ],
        );
      },
    );
  }
}
