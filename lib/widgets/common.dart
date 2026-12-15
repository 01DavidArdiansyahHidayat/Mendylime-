import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../screens/login_screen.dart';
import '../theme/app_colors.dart';

void tampilkanPesan(BuildContext context, String teks) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}

/// Untuk pesan saat tidak ada context yang aktif (misalnya setelah pindah halaman).
void tampilkanPesanGlobal(String teks) {
  appMessengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}

Future<bool> konfirmasi(BuildContext context, String pertanyaan) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(pertanyaan, style: const TextStyle(color: AppColors.textDark, height: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal', style: TextStyle(color: AppColors.textGrey)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.blue),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Ya'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void keLogin(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}

/// Kartu putih datar dengan garis tepi tipis.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: onTap == null
          ? box
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: box,
              ),
            ),
    );
  }
}

/// Kotak peringatan atau informasi.
class NoticeBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final Color iconColor;

  const NoticeBox({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
    this.color = const Color(0x33FFBD59),
    this.iconColor = AppColors.textDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textDark, fontSize: 14, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Tampilan kosong yang ramah ketika belum ada data.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String judul;
  final String sub;

  const EmptyState({super.key, required this.icon, required this.judul, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: AppColors.tintSoft, shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.blue, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textGrey, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Lingkaran emoji mood.
class MoodFace extends StatelessWidget {
  final int tingkat;
  final double size;
  final bool selected;

  const MoodFace({super.key, required this.tingkat, this.size = 56, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.tint : AppColors.white,
        border: Border.all(
          color: selected ? AppColors.blue : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: Text(_emoji(tingkat), style: TextStyle(fontSize: size * 0.5)),
    );
  }
}

String _emoji(int tingkat) {
  const emoji = ['', '😢', '😔', '😐', '🙂', '😄'];
  if (tingkat < 1 || tingkat > 5) return '';
  return emoji[tingkat];
}
