import 'package:flutter/material.dart';
import 'package:sofgo/models/login_session.dart';
import 'package:sofgo/pages/register_page.dart';
import 'package:sofgo/services/auth_service.dart';
import 'package:sofgo/theme/app_theme.dart';

class FormTextInput extends StatefulWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String? placeholder;
  final String? errorMessage;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;

  const FormTextInput({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    this.placeholder,
    this.errorMessage,
    this.textInputAction,
    this.keyboardType,
  });

  @override
  State<FormTextInput> createState() => _FormTextInputState();
}

class _FormTextInputState extends State<FormTextInput> {
  String? currentErrorMessage;

  @override
  void initState() {
    super.initState();
    currentErrorMessage = widget.errorMessage;
  }

  @override
  void didUpdateWidget(covariant FormTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (currentErrorMessage != widget.errorMessage) {
      currentErrorMessage = widget.errorMessage;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.label,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: currentErrorMessage != null
                    ? AppTheme.error
                    : AppTheme.divider,
                width: 1.5,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              children: [
                Icon(widget.icon, size: 20, color: AppTheme.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    keyboardType: widget.keyboardType,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14.5,
                    ),
                    textInputAction: widget.textInputAction,
                    decoration: InputDecoration(
                      hintText: widget.placeholder,
                      hintStyle: const TextStyle(color: AppTheme.textMuted),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (currentErrorMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              currentErrorMessage!,
              style: const TextStyle(
                color: AppTheme.error,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class FormPasswordInput extends StatefulWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String? placeholder;
  final String? errorMessage;
  final TextInputAction? textInputAction;

  const FormPasswordInput({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    this.placeholder,
    this.errorMessage,
    this.textInputAction,
  });

  @override
  State<FormPasswordInput> createState() => _FormPasswordInputState();
}

class _FormPasswordInputState extends State<FormPasswordInput> {
  String? currentErrorMessage;
  bool isHidden = true;

  @override
  void initState() {
    super.initState();
    currentErrorMessage = widget.errorMessage;
  }

  @override
  void didUpdateWidget(covariant FormPasswordInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (currentErrorMessage != widget.errorMessage) {
      currentErrorMessage = widget.errorMessage;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.label,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: currentErrorMessage != null
                    ? AppTheme.error
                    : AppTheme.divider,
                width: 1.5,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              children: [
                Icon(widget.icon, size: 20, color: AppTheme.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    obscureText: isHidden,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14.5,
                    ),
                    textInputAction: widget.textInputAction,
                    decoration: InputDecoration(
                      hintText: widget.placeholder,
                      hintStyle: const TextStyle(color: AppTheme.textMuted),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      isHidden = !isHidden;
                    });
                  },
                  child: Icon(
                    isHidden ? Icons.visibility : Icons.visibility_off,
                    size: 20,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (currentErrorMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              currentErrorMessage!,
              style: const TextStyle(
                color: AppTheme.error,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class FormTextButton extends StatelessWidget {
  final String text;
  final void Function()? onTap;
  final Color? backgroundColor;
  final Color? fontColor;
  final double? borderRadius;
  final bool isLoading;

  const FormTextButton({
    super.key,
    required this.text,
    this.onTap,
    this.backgroundColor,
    this.fontColor,
    this.borderRadius,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor ?? AppTheme.primary,
      borderRadius: BorderRadius.circular(borderRadius ?? 999),
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius ?? 999),
        onTap: isLoading ? null : onTap,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: fontColor ?? Colors.black,
                      ),
                    )
                  : Text(
                      text,
                      style: TextStyle(
                        color: fontColor ?? Colors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  final Future<void> Function(LoginSession) changeLoginSession;
  const LoginPage({super.key, required this.changeLoginSession});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  String? emailErrorMessage;
  String? passwordErrorMessage;
  String? formErrorMessage;
  bool _isLoading = false;

  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9\-\._]+@[a-zA-Z0-9\-]+\.[a-zA-Z\.]+$');

  Future<void> _handleLoginTap() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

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
      emailErrorMessage = nextEmailErr;
      passwordErrorMessage = nextPassErr;
      formErrorMessage = null;
    });

    if (nextEmailErr != null || nextPassErr != null) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final session = await AuthService.login(email, password);
      await widget.changeLoginSession(session);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Assalamu\'alaikum, ${session.displayName}'),
        ),
      );
      Navigator.of(context).pop();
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
                      const SizedBox(height: 16),
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: AppTheme.emeraldGradient,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Masuk ke Sofgo',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Dengarkan murottal & simpan ayat favoritmu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 36),
                      FormTextInput(
                        label: 'Email',
                        icon: Icons.email_outlined,
                        controller: emailController,
                        placeholder: 'nama@email.com',
                        errorMessage: emailErrorMessage,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 18),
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
                      const SizedBox(height: 32),
                      FormTextButton(
                        text: 'Masuk',
                        backgroundColor: AppTheme.primary,
                        fontColor: Colors.black,
                        borderRadius: 999,
                        isLoading: _isLoading,
                        onTap: _handleLoginTap,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textPrimary,
                            side: const BorderSide(color: AppTheme.divider),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Kembali',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Belum punya akun? ',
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
                                        builder: (context) => RegisterPage(
                                          changeLoginSession:
                                              widget.changeLoginSession,
                                        ),
                                      ),
                                    );
                                  },
                            child: const Text(
                              'Daftar',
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
