import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/gradient_button.dart';
import 'chat_screen.dart';

/// Bantuan dan rujukan (FR-14, FR-18) serta pintu masuk Chat AI (FR-16) dan Chat Profesional (FR-15).
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  void _buka(BuildContext context, String jenis) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(jenis: jenis)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan & Chat')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // Arahan darurat selalu terlihat paling atas (FR-18).
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.danger.withAlpha(24),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.danger.withAlpha(90)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text(
                      'Dalam bahaya atau tidak aman?',
                      style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hubungi layanan darurat sekarang, atau minta bantuan orang yang kamu percaya di dekatmu.',
                  style: TextStyle(color: AppColors.textDark, height: 1.45),
                ),
                const SizedBox(height: 12),
                _SalinKontak(nama: 'Layanan Darurat', kontak: '112'),
              ],
            ),
          ),
          const SectionTitle('Chat'),
          GradientButton(label: 'Chat AI', onPressed: () => _buka(context, 'ai')),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              side: const BorderSide(color: AppColors.blue),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => _buka(context, 'profesional'),
            child: const Text('Chat Profesional', style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 10),
          const Text(
            'Chat AI membantu menenangkan diri dan menyusun perasaanmu. AI tidak memberi diagnosis atau resep obat, dan bukan pengganti psikolog.',
            style: TextStyle(color: AppColors.textGrey, fontSize: 13, height: 1.45),
          ),
          const SectionTitle('Kontak bantuan'),
          ListenableBuilder(
            listenable: appStore,
            builder: (context, _) {
              final daftar = appStore.allHelp;
              if (daftar.isEmpty) {
                return const EmptyState(
                  icon: Icons.support_agent,
                  judul: 'Belum ada kontak bantuan',
                  sub: 'Informasi bantuan akan ditambahkan oleh admin.',
                );
              }
              return Column(
                children: [for (final h in daftar) _KartuBantuan(item: h)],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KartuBantuan extends StatelessWidget {
  final HelpContact item;

  const _KartuBantuan({required this.item});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.nama,
            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDark, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(item.keterangan, style: const TextStyle(color: AppColors.textGrey, height: 1.4)),
          const SizedBox(height: 10),
          _SalinKontak(nama: item.nama, kontak: item.kontak),
        ],
      ),
    );
  }
}

/// Kontak yang dapat disalin dengan satu ketukan.
class _SalinKontak extends StatelessWidget {
  final String nama;
  final String kontak;

  const _SalinKontak({required this.nama, required this.kontak});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: kontak));
        if (context.mounted) tampilkanPesan(context, 'Nomor $kontak disalin');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.phone_outlined, size: 18, color: AppColors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                kontak,
                style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.copy_rounded, size: 16, color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }
}
