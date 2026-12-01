import 'package:flutter/material.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/pages/login_page.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';

class RegisterPage extends StatefulWidget {
  final Future<void> Function(LoginSession) changeLoginSession;

  const RegisterPage({
    super.key,
    required this.changeLoginSession,
  });

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  String? nameErrorMessage;
  String? emailErrorMessage;
  String? passwordErrorMessage;
  String? formErrorMessage;
  bool _isLoading = false;

  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9\-\._]+@[a-zA-Z0-9\-]+\.[a-zA-Z\.]+$');

  Future<void> _handleRegisterTap() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    String? nextNameErr;
    if (name.length > 100) {
      nextNameErr = 'Nama maksimal 100 karakter';
    }

    String? nextEmailErr;
    if (email.isEmpty) {
      nextEmailErr = 'Email wajib diisi';
    } else if (!_emailRegex.hasMatch(email) || email.length > 100) {
      nextEmailErr = 'Format email tidak valid';
    }

    String? nextPassErr;
    if (password.isEmpty) {
      nextPassErr = 'Password wajib diisi';
    } else if (password.length < 8) {
      nextPassErr = 'Password minimal 8 karakter';
    } else if (password.length > 100) {
      nextPassErr = 'Password maksimal 100 karakter';
    }

    setState(() {
      nameErrorMessage = nextNameErr;
      emailErrorMessage = nextEmailErr;
      passwordErrorMessage = nextPassErr;
      formErrorMessage = null;
    });

    if (nextNameErr != null || nextEmailErr != null || nextPassErr != null) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await AuthService.register(name, email, password);

      try {
        final session = await AuthService.login(email, password);
        await widget.changeLoginSession(session);
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Akun dibuat! Selamat datang, ${session.displayName}'),
          ),
        );
        Navigator.of(context).pop();
      } on AuthException {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil dibuat, silakan masuk'),
          ),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => LoginPage(
              changeLoginSession: widget.changeLoginSession,
            ),
          ),
        );
      }
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        formErrorMessage = e.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: AppTheme.emeraldGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.35),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.person_add_alt_1_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Daftar Akun Baru',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Buat akun Sofgo untuk menyimpan koleksi ayatmu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      FormTextInput(
                        label: 'Nama',
                        icon: Icons.person_outline_rounded,
                        controller: nameController,
                        placeholder: 'Nama lengkap (opsional)',
                        errorMessage: nameErrorMessage,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),
                      FormTextInput(
                        label: 'Email',
                        icon: Icons.email_outlined,
                        controller: emailController,
                        placeholder: 'nama@email.com',
                        errorMessage: emailErrorMessage,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      FormPasswordInput(
                        label: 'Password',
                        icon: Icons.lock_outline_rounded,
                        controller: passwordController,
                        placeholder: 'Minimal 8 karakter',
                        errorMessage: passwordErrorMessage,
                        textInputAction: TextInputAction.done,
                      ),
                      if (formErrorMessage != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.error.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.error.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppTheme.error,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  formErrorMessage!,
                                  style: const TextStyle(
                                    color: AppTheme.error,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: 28),
                      FormTextButton(
                        text: 'Daftar',
                        backgroundColor: AppTheme.primary,
                        fontColor: Colors.black,
                        borderRadius: 999,
                        isLoading: _isLoading,
                        onTap: _handleRegisterTap,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Sudah punya akun? ',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13.5,
                            ),
                          ),
                          GestureDetector(
                            onTap: _isLoading
                                ? null
                                : () {
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (context) => LoginPage(
                                          changeLoginSession:
                                              widget.changeLoginSession,
                                        ),
                                      ),
                                    );
                                  },
                            child: const Text(
                              'Masuk',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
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
