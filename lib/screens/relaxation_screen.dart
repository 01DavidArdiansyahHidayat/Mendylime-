import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/content.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';

/// Latihan relaksasi (FR-12, UC-10): pilih latihan, lalu ikuti panduan.
class RelaxationScreen extends StatelessWidget {
  const RelaxationScreen({super.key});

  IconData _ikon(String id) {
    switch (id) {
      case 'napas':
        return Icons.air;
      case 'grounding':
        return Icons.visibility_outlined;
      default:
        return Icons.accessibility_new;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Relaksasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const Text(
            'Pilih latihan yang sesuai dengan kondisimu sekarang. Lakukan dengan santai, tidak perlu terburu-buru.',
            style: TextStyle(color: AppColors.textGrey, height: 1.5),
          ),
          const SizedBox(height: 16),
          for (final ex in relaxExercises)
            AppCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => _LatihanPage(latihan: ex)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: AppColors.blue.withAlpha(40), shape: BoxShape.circle),
                    child: Icon(_ikon(ex.id), color: AppColors.textDark),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ex.judul,
                          style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ex.deskripsi,
                          style: const TextStyle(color: AppColors.textGrey, height: 1.35),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '±${ex.menit} menit',
                          style: const TextStyle(color: AppColors.blue, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textGrey),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LatihanPage extends StatelessWidget {
  final RelaxExercise latihan;

  const _LatihanPage({required this.latihan});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(latihan.judul)),
      body: latihan.id == 'napas' ? const _PanduanNapas() : _PanduanLangkah(latihan: latihan),
    );
  }
}

/// Animasi pernapasan 4-4-4: tarik napas, tahan, hembuskan, tahan (masing-masing 4 detik).
class _PanduanNapas extends StatefulWidget {
  const _PanduanNapas();

  @override
  State<_PanduanNapas> createState() => _PanduanNapasState();
}

class _PanduanNapasState extends State<_PanduanNapas> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      if (_controller.isAnimating) {
        _controller.stop();
      } else {
        _controller.repeat();
        appStore.catatRelaksasi();
      }
    });
  }

  double _skala(double nilai) {
    final fase = (nilai * 4).floor();
    final p = (nilai * 4) - fase;
    switch (fase) {
      case 0:
        return 0.6 + 0.4 * p;
      case 1:
        return 1.0;
      case 2:
        return 1.0 - 0.4 * p;
      default:
        return 0.6;
    }
  }

  String _label(double nilai) {
    switch ((nilai * 4).floor()) {
      case 0:
        return 'Tarik napas';
      case 2:
        return 'Hembuskan';
      default:
        return 'Tahan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Ikuti lingkaran. Saat membesar, tarik napas lewat hidung. Saat mengecil, hembuskan perlahan lewat mulut.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textGrey, height: 1.5),
        ),
        const SizedBox(height: 28),
        Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final nilai = _controller.value;
              return Column(
                children: [
                  Transform.scale(
                    scale: _skala(nilai),
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: AppColors.blue.withAlpha(200),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    _controller.isAnimating ? _label(nilai) : 'Siap?',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 28),
        GradientButton(
          label: _controller.isAnimating ? 'Berhenti' : 'Mulai',
          onPressed: _toggle,
        ),
      ],
    );
  }
}

/// Panduan langkah demi langkah (grounding dan pindai tubuh).
class _PanduanLangkah extends StatefulWidget {
  final RelaxExercise latihan;

  const _PanduanLangkah({required this.latihan});

  @override
  State<_PanduanLangkah> createState() => _PanduanLangkahState();
}

class _PanduanLangkahState extends State<_PanduanLangkah> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final langkah = widget.latihan.langkah;
    final selesai = _i >= langkah.length;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: selesai ? 1 : (_i + 1) / langkah.length,
              minHeight: 6,
              color: AppColors.blue,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              selesai ? 'Selesai' : 'Langkah ${_i + 1} dari ${langkah.length}',
              style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
            ),
          ),
          const Spacer(),
          if (selesai) ...[
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: AppColors.success.withAlpha(40), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.success, size: 48),
            ),
            const SizedBox(height: 18),
            const Text(
              'Bagus, latihannya selesai.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textDark, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Perhatikan bagaimana perasaanmu sekarang. Kamu bisa mencatatnya di menu Mood.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textGrey, height: 1.5),
            ),
          ] else ...[
            Text(
              langkah[_i],
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textDark, fontSize: 22, fontWeight: FontWeight.w700, height: 1.4),
            ),
          ],
          const Spacer(),
          Row(
            children: [
              if (_i > 0 && !selesai)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => setState(() => _i--),
                  child: const Text('Kembali', style: TextStyle(color: AppColors.textDark)),
                ),
              if (_i > 0 && !selesai) const SizedBox(width: 12),
              Expanded(
                child: GradientButton(
                  label: selesai ? 'Tutup' : (_i == langkah.length - 1 ? 'Selesai' : 'Lanjut'),
                  onPressed: selesai
                      ? () => Navigator.pop(context)
                      : () {
                          if (_i == langkah.length - 1) appStore.catatRelaksasi();
                          setState(() => _i++);
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
