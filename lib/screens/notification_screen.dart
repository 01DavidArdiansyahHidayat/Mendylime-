import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

/// Notifikasi (FR-13, UC-13).
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          TextButton(
            onPressed: () {
              appStore.markAllRead();
              tampilkanPesan(context, 'Semua notifikasi ditandai dibaca');
            },
            child: const Text('Tandai dibaca'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final list = appStore.myNotifications;
          if (list.isEmpty) {
            return const Center(child: Text('Belum ada notifikasi.'));
          }
          final idUser = appStore.currentUser?.id;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final n in list) _tile(n, idUser),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(AppNotification n, String? idUser) {
    final belumDibaca = !n.dibacaOleh.contains(idUser);
    return AppCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        onTap: () => appStore.markRead(n.id),
        leading: CircleAvatar(
          backgroundColor: belumDibaca ? AppColors.orange : AppColors.border,
          child: const Icon(Icons.notifications_outlined, color: AppColors.textDark),
        ),
        title: Text(
          n.judul,
          style: TextStyle(
            fontWeight: belumDibaca ? FontWeight.w800 : FontWeight.w500,
            color: AppColors.textDark,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${n.isi}\n${formatWaktu(n.waktu)}',
            style: const TextStyle(color: AppColors.textGrey, height: 1.4),
          ),
        ),
      ),
    );
  }
}
