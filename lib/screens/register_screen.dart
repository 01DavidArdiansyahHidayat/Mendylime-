import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../services/firebase_account_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_ui.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// Registrasi akun mahasiswa/psikolog. Logika FR-01, UC-01, dan UC-21 tetap utuh.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _prodi = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();
  final _nomorProfesional = TextEditingController();
  final _bidangKeahlian = TextEditingController();
  String _role = 'mahasiswa';
  bool _obscure = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nama.dispose();
    _prodi.dispose();
    _email.dispose();
    _password.dispose();
    _konfirmasi.dispose();
    _nomorProfesional.dispose();
    _bidangKeahlian.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await FirebaseAccountService.instance.register(
        name: _nama.text,
        email: _email.text,
        password: _password.text,
        studyProgram: _prodi.text,
        role: _role,
        professionalNumber: _nomorProfesional.text,
        expertise: _bidangKeahlian.text,
      );
      // Profil akun disimpan di Firestore; password tidak disimpan di SharedPreferences.
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false,
      );
      tampilkanPesanGlobal('Akun dibuat. Periksa email untuk verifikasi sebelum masuk.');
    } on FirebaseAuthException catch (e) {
      if (mounted) tampilkanPesan(context, e.message ?? 'Registrasi Firebase gagal (${e.code}).');
    } catch (e) {
      if (mounted) tampilkanPesan(context, e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthBackButton(),
                const SizedBox(height: 48),
                const Center(child: AuthLogo(width: 205)),
                const SizedBox(height: 32),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'Daftar Sebentar\nbikin makin happy!',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text(
                    'Lengkapi Data Diri Kamu',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AuthField(
                  controller: _nama,
                  hint: 'Username',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),
                AuthField(
                  controller: _email,
                  hint: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return 'Email wajib diisi';
                    return isEmailValid(t) ? null : 'Format email tidak valid';
                  },
                ),
                const SizedBox(height: 14),
                AuthField(
                  controller: _password,
                  hint: 'Password',
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (v) => validatePassword(v ?? ''),
                  suffixIcon: IconButton(
                    tooltip: _obscure
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xFF8C8C8C),
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                const SizedBox(height: 14),
                AuthField(
                  controller: _konfirmasi,
                  hint: 'Confirm Password',
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      v != _password.text ? 'Password tidak sama' : null,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Informasi akun',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _RoleDropdown(
                  value: _role,
                  onChanged: (value) =>
                      setState(() => _role = value ?? 'mahasiswa'),
                ),
                const SizedBox(height: 14),
                AuthField(
                  controller: _prodi,
                  hint: _role == 'psikolog'
                      ? 'Institusi / tempat praktik'
                      : 'Program studi',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Program studi atau institusi wajib diisi'
                      : null,
                ),
                if (_role == 'psikolog') ...[
                  const SizedBox(height: 14),
                  AuthField(
                    controller: _nomorProfesional,
                    hint: 'Nomor registrasi profesional',
                    textInputAction: TextInputAction.next,
                    validator: (v) => _role == 'psikolog' &&
                            (v == null || v.trim().isEmpty)
                        ? 'Nomor registrasi profesional wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  AuthField(
                    controller: _bidangKeahlian,
                    hint: 'Bidang keahlian',
                    textInputAction: TextInputAction.next,
                    validator: (v) => _role == 'psikolog' &&
                            (v == null || v.trim().isEmpty)
                        ? 'Bidang keahlian wajib diisi'
                        : null,
                  ),
                ],
                const SizedBox(height: 18),
                NoticeBox(
                  icon: Icons.lock_outline,
                  text: _role == 'psikolog'
                      ? 'Pengajuan akun Psikolog harus diverifikasi Admin sebelum dapat digunakan.'
                      : 'Akun menggunakan Firebase Authentication. Verifikasi email wajib dilakukan sebelum login.',
                ),
                const SizedBox(height: 8),
                AuthPrimaryButton(
                  label: _role == 'psikolog'
                      ? 'Ajukan Akun Psikolog'
                      : 'Daftar',
                  onPressed: _daftar,
                ),
                const SizedBox(height: 28),
                Center(
                  child: AuthFooterLink(
                    leading: 'sudah punya akun ? ',
                    action: 'masuk',
                    trailing: ' disini',
                    onTap: () => Navigator.maybePop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;

  const _RoleDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        onChanged: onChanged,
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        style: const TextStyle(
          fontFamily: 'Poppins',
          color: AppColors.textDark,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.authBlue, width: 1.4),
          ),
        ),
        items: const [
          DropdownMenuItem(value: 'mahasiswa', child: Text('Mahasiswa')),
          DropdownMenuItem(
            value: 'psikolog',
            child: Text('Psikolog (perlu verifikasi Admin)'),
          ),
        ],
      ),
    );
  }
}