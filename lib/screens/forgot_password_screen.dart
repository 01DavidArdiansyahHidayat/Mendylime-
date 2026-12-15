import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_ui.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// Pemulihan kata sandi melalui tautan resmi Firebase Authentication.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  bool _sent = false;
  String? _emailError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email harus diisi';
    if (!isEmailValid(email)) return 'Format email tidak valid';
    return _emailError;
  }

  Future<void> _sendResetLink() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _emailError = null; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _email.text.trim().toLowerCase(),
      );
      if (mounted) setState(() => _sent = true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _emailError = e.code == 'user-not-found'
          ? 'Email tidak ditemukan.'
          : (e.message ?? 'Tautan reset gagal dikirim.'));
      _formKey.currentState!.validate();
    } catch (e) {
      if (mounted) setState(() => _emailError = 'Firebase belum siap: $e');
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _back() {
    if (_sent) {
      setState(() => _sent = false);
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthBackButton(onPressed: _back),
              const SizedBox(height: 10),
              const Center(child: AuthLogo(width: 185)),
              const SizedBox(height: 20),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    _sent ? 'assets/images/gambar_2.jpg' : 'assets/images/gambar_1.jpg',
                    width: 205, height: 210, fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _sent ? 'Periksa Email' : 'Lupa Password?',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black),
              ),
              const SizedBox(height: 8),
              Text(
                _sent
                    ? 'Jika alamat email terdaftar, Firebase akan mengirim tautan untuk membuat password baru.'
                    : 'Masukkan email akun. Kami akan mengirim tautan pemulihan password.',
                style: const TextStyle(color: AppColors.textGrey, fontSize: 12, height: 1.5),
              ),
              const SizedBox(height: 24),
              if (!_sent) ...[
                Form(
                  key: _formKey,
                  child: AuthField(
                    controller: _email,
                    hint: 'Email akun',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    validator: _validateEmail,
                    onChanged: (_) {
                      if (_emailError != null) setState(() => _emailError = null);
                    },
                    onFieldSubmitted: (_) => _sendResetLink(),
                  ),
                ),
                const SizedBox(height: 24),
                AuthPrimaryButton(
                  label: _loading ? 'Mengirim...' : 'Kirim Tautan Reset',
                  loading: _loading,
                  onPressed: _sendResetLink,
                ),
              ] else ...[
                Text('Email: ${_email.text.trim()}', style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 12)),
                const SizedBox(height: 16),
                const NoticeBox(
                  icon: Icons.mark_email_read_outlined,
                  text: 'Periksa kotak masuk dan folder spam. Ikuti tautan Firebase untuk mengganti password. Aplikasi tidak mengganti password secara lokal.',
                ),
                const SizedBox(height: 12),
                AuthPrimaryButton(
                  label: 'Kembali ke Login',
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                'Pemulihan password ditangani Firebase Authentication. Jangan membagikan tautan reset kepada orang lain.',
                style: TextStyle(color: AppColors.textGrey, fontSize: 10, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
