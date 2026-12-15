import 'package:flutter/material.dart';

/// Palet Mendylime.
/// Biru adalah warna utama (tombol, ikon, fokus, judul aksen).
/// Warna lain dipakai hanya untuk latar yang tenang dan untuk status.
class AppColors {
  AppColors._();

  // Warna utama
  static const Color blue = Color(0xFF2162D5);       // tombol, ikon, fokus, pilihan aktif
  static const Color blueDark = Color(0xFF174BB5);   // tekan dan header login

  // Warna khusus alur autentikasi, diambil dari referensi Figma.
  static const Color authBlue = Color(0xFF0765F6);
  static const Color authPanel = Color(0xFFD1E3FF);

  // Tint biru untuk latar pilihan, ikon, dan bubble
  static const Color tintSoft = Color(0xFFEEF4FD);
  static const Color tint = Color(0xFFDCE8FB);
  static const Color tintStrong = Color(0xFFC5D8F7);

  // Netral
  static const Color background = Color(0xFFF5F8FD);
  static const Color textDark = Color(0xFF1B2A41);
  static const Color textGrey = Color(0xFF5B6B82);
  static const Color border = Color(0xFFDDE6F3);
  static const Color white = Color(0xFFFFFFFF);

  // Status
  static const Color orange = Color(0xFFFFBD59);
  static const Color danger = Color(0xFFD9534F);
  static const Color success = Color(0xFF2E9E6A);

  /// Warna level risiko skrining.
  static Color levelColor(String level) {
    switch (level) {
      case 'Rendah':
        return success;
      case 'Sedang':
        return const Color(0xFFD97706);
      default:
        return danger;
    }
  }
}
