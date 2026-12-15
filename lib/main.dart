
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'services/firebase_account_service.dart';
import 'data/app_store.dart';
import 'screens/splash_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase menggunakan konfigurasi FlutterFire.
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    debugPrint('Firebase berhasil diinisialisasi.');
  } catch (e, stackTrace) {
    debugPrint('Firebase initialization error: $e');
    debugPrintStack(stackTrace: stackTrace);
  }

  // Memuat penyimpanan lokal.
  await appStore.load();

  // Memulihkan sesi pengguna jika Firebase tersedia.
  if (Firebase.apps.isNotEmpty) {
    try {
      FirebaseFirestore.instance.settings =
          const Settings(persistenceEnabled: true);

      final profile =
          await FirebaseAccountService.instance.currentProfile();

      if (profile != null) {
        await appStore.loginWithFirebaseProfile(profile);
      } else {
        appStore.logout();
      }
    } catch (e) {
      debugPrint('Pemulihan sesi/cloud ditunda: $e');
    }
  }

  runApp(const MendylimeApp());
}

class MendylimeApp extends StatelessWidget {
  const MendylimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mendylime',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      scaffoldMessengerKey: appMessengerKey,
      builder: (context, child) => ColoredBox(
        color: AppColors.background,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: child,
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
