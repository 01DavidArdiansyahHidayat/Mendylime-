
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/app_store.dart';
import '../services/firebase_account_service.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_ui.dart';
import '../widgets/common.dart';
import 'admin_screen.dart';
import 'forgot_password_screen.dart';
import 'home_screen.dart';
import 'psychologist_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  bool _isResendingVerification = false;

  String? _emailLoginError;
  String? _passwordLoginError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // =====================================================
  // VALIDASI EMAIL
  // =====================================================

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email harus diisi';
    }

    if (!isEmailValid(email)) {
      return 'Email salah';
    }

    if (_emailLoginError != null) {
      return _emailLoginError;
    }

    return null;
  }

  // =====================================================
  // VALIDASI PASSWORD
  // =====================================================

  String? _validatePassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Password harus diisi';
    }

    if (_passwordLoginError != null) {
      return _passwordLoginError;
    }

    return validatePassword(password);
  }

  // =====================================================
  // KETIKA EMAIL DIUBAH
  // =====================================================

  void _onEmailChanged(String value) {
    if (_emailLoginError != null ||
        _passwordLoginError != null) {
      setState(() {
        _emailLoginError = null;
        _passwordLoginError = null;
      });

      _formKey.currentState?.validate();
    }
  }

  // =====================================================
  // KETIKA PASSWORD DIUBAH
  // =====================================================

  void _onPasswordChanged(String value) {
    if (_passwordLoginError != null) {
      setState(() {
        _passwordLoginError = null;
      });

      _formKey.currentState?.validate();
    }
  }

  // =====================================================
  // PROSES LOGIN
  // =====================================================

  Future<void> _submit() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _emailLoginError = null;
      _passwordLoginError = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final email = _emailController.text.trim().toLowerCase();
    final isLocalAdmin = email == 'admin@mendylime.id';

    String? error;

    try {
      if (isLocalAdmin && Firebase.apps.isEmpty) {
        error = appStore.login(
          email,
          _passwordController.text,
          rememberSession: _rememberMe,
        );
      } else {
        final profile =
            await FirebaseAccountService.instance.signInVerified(
          email: email,
          password: _passwordController.text,
        );

        await appStore.loginWithFirebaseProfile(
          profile,
          rememberSession: _rememberMe,
        );
      }
    } on FirebaseAuthException catch (e) {
      error = e.message ?? 'Login Firebase gagal (${e.code}).';
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (error != null) {
      tampilkanPesan(context, error);
      return;
    }

    final loggedInUser = appStore.currentUser;

    if (loggedInUser == null) {
      tampilkanPesan(
        context,
        'Profil pengguna tidak ditemukan. Silakan coba lagi.',
      );
      return;
    }

    if (loggedInUser.isPsychologist &&
        !loggedInUser.isApproved) {
      await FirebaseAccountService.instance.signOut();
      appStore.logout();

      if (mounted) {
        tampilkanPesan(
          context,
          'Akun Psikolog masih menunggu verifikasi Admin.',
        );
      }

      return;
    }

    final Widget destination = loggedInUser.isAdmin
        ? const AdminScreen()
        : loggedInUser.isPsychologist
            ? const PsychologistScreen()
            : const HomeScreen();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  }

  // =====================================================
  // KIRIM ULANG EMAIL VERIFIKASI
  // =====================================================

  Future<void> _kirimUlangVerifikasi() async {
    if (_isResendingVerification) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!isEmailValid(email)) {
      tampilkanPesan(
        context,
        'Masukkan email yang valid terlebih dahulu.',
      );
      return;
    }

    if (password.isEmpty) {
      tampilkanPesan(
        context,
        'Masukkan password terlebih dahulu.',
      );
      return;
    }

    setState(() {
      _isResendingVerification = true;
    });

    try {
      final sent =
          await FirebaseAccountService.instance.sendVerificationAgain(
        email: email,
        password: password,
      );

      if (!mounted) return;

      if (sent) {
        tampilkanPesanGlobal(
          'Permintaan pengiriman verifikasi berhasil. '
          'Periksa Inbox dan folder Spam email kamu.',
        );
      } else {
        tampilkanPesan(
          context,
          'Email sudah terverifikasi. Silakan login.',
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'user-not-found':
          message = 'Akun dengan email tersebut tidak ditemukan.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Email atau password yang dimasukkan salah.';
          break;
        case 'too-many-requests':
          message =
              'Terlalu banyak percobaan. Coba kembali beberapa saat lagi.';
          break;
        case 'network-request-failed':
          message = 'Periksa koneksi internet kamu.';
          break;
        default:
          message =
              e.message ?? 'Gagal mengirim verifikasi (${e.code}).';
      }

      tampilkanPesan(context, message);
    } catch (e) {
      if (!mounted) return;

      tampilkanPesan(
        context,
        e.toString().replaceFirst('Bad state: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isResendingVerification = false;
        });
      }
    }
  }

  // =====================================================
  // LOGIN SOSIAL
  // =====================================================

  void _infoLoginSosial(String provider) {
    tampilkanPesan(
      context,
      'Login dengan $provider belum tersedia pada prototipe ini.',
    );
  }

  // =====================================================
  // TAMPILAN LOGIN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                        child: AuthBackButton(),
                      ),

                      const SizedBox(height: 16),

                      const Center(
                        child: AuthLogo(width: 235),
                      ),

                      const SizedBox(height: 30),

                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(
                            36,
                            30,
                            36,
                            24,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.authPanel,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(42),
                              topRight: Radius.circular(42),
                            ),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Ayo Login,\nbiar harimu makin happy!',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),

                                const SizedBox(height: 44),

                                // EMAIL

                                AuthField(
                                  controller: _emailController,
                                  hint: 'Email',
                                  keyboardType:
                                      TextInputType.emailAddress,
                                  textInputAction:
                                      TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.username,
                                    AutofillHints.email,
                                  ],
                                  validator: _validateEmail,
                                  onChanged: _onEmailChanged,
                                ),

                                const SizedBox(height: 16),

                                // PASSWORD

                                AuthField(
                                  controller: _passwordController,
                                  hint: 'Password',
                                  obscureText: _obscurePassword,
                                  textInputAction:
                                      TextInputAction.done,
                                  autofillHints: const [
                                    AutofillHints.password,
                                  ],
                                  validator: _validatePassword,
                                  onChanged: _onPasswordChanged,
                                  onFieldSubmitted: (_) => _submit(),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Tampilkan password'
                                        : 'Sembunyikan password',
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: const Color(0xFF8C8C8C),
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword =
                                            !_obscurePassword;
                                      });
                                    },
                                  ),
                                ),

                                const SizedBox(height: 24),

                                // TOMBOL LOGIN

                                AuthPrimaryButton(
                                  label: 'Login',
                                  loading: _isSubmitting,
                                  onPressed: _submit,
                                ),

                                // TOMBOL KIRIM ULANG VERIFIKASI

                                TextButton(
                                  onPressed:
                                      _isResendingVerification ||
                                              _isSubmitting
                                          ? null
                                          : _kirimUlangVerifikasi,
                                  child: _isResendingVerification
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child:
                                              CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          'Belum menerima email verifikasi? '
                                          'Kirim ulang',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: AppColors.authBlue,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),

                                const SizedBox(height: 8),

                                // INGAT LOGIN DAN LUPA PASSWORD

                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            _rememberMe = !_rememberMe;
                                          });
                                        },
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: Checkbox(
                                                  value: _rememberMe,
                                                  onChanged: (value) {
                                                    setState(() {
                                                      _rememberMe =
                                                          value ?? true;
                                                    });
                                                  },
                                                  activeColor:
                                                      AppColors.authBlue,
                                                  shape:
                                                      const CircleBorder(),
                                                  side: const BorderSide(
                                                    color: AppColors.white,
                                                    width: 1.5,
                                                  ),
                                                  materialTapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                ),
                                              ),

                                              const SizedBox(width: 6),

                                              const Flexible(
                                                child: Text(
                                                  'Simpan Riwayat Login',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.black,
                                                    fontSize: 9.5,
                                                    fontWeight:
                                                        FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),

                                    TextButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const ForgotPasswordScreen(),
                                          ),
                                        );
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.black,
                                        padding:
                                            const EdgeInsets.only(left: 8),
                                        minimumSize: const Size(0, 36),
                                        tapTargetSize:
                                            MaterialTapTargetSize
                                                .shrinkWrap,
                                      ),
                                      child: const Text(
                                        'Lupa Password?',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 24),

                                // PEMBATAS LOGIN SOSIAL

                                Row(
                                  children: const [
                                    Expanded(
                                      child: Divider(
                                        color: Colors.black54,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        'login dengan',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 18),

                                // GOOGLE DAN APPLE

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    _SocialButton(
                                      label: 'Google',
                                      onTap: () =>
                                          _infoLoginSosial('Google'),
                                      child: const Text(
                                        'G',
                                        style: TextStyle(
                                          color: Color(0xFF4285F4),
                                          fontSize: 32,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 18),

                                    _SocialButton(
                                      label: 'Apple',
                                      onTap: () =>
                                          _infoLoginSosial('Apple'),
                                      child: const Icon(
                                        Icons.apple,
                                        color: Colors.black,
                                        size: 34,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 38),

                                // DAFTAR AKUN

                                Center(
                                  child: AuthFooterLink(
                                    leading: 'Belum punya akun ? ',
                                    action: 'Daftar',
                                    trailing: ' disini',
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const RegisterScreen(),
                                        ),
                                      );
                                    },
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
              ),
            );
          },
        ),
      ),
    );
  }
}

// =====================================================
// TOMBOL LOGIN SOSIAL
// =====================================================

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget child;
  final VoidCallback onTap;

  const _SocialButton({
    required this.label,
    required this.child,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Login dengan $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: child,
          ),
        ),
      ),
    );
  }
}
