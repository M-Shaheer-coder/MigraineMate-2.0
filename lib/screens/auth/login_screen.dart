import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/aurora_background.dart';
import 'register_screen.dart';
import '../home/home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  late final _auth = AuthService();

  bool _busy = false;
  bool _hide = true;

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      await _auth.login(
        _email.text.trim(),
        _password.text,
      );

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const HomeShell(),
          ),
          (_) => false,
        );
      }
    } catch (e) {
      _message('Login failed. Check your email and password.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _forgotPassword() async {
    if (_email.text.trim().isEmpty) {
      _message('Please enter your email address first.');
      return;
    }

    try {
      await _auth.resetPassword(_email.text.trim());

      if (mounted) {
        _message('Password reset email sent. Check your inbox.');
      }
    } catch (e) {
      if (mounted) {
        _message('Could not send reset email. Please try again.');
      }
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.dustyGrape,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Theme(
      data: AppTheme.dark,
      child: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 30,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    _buildBrand(),
                    const SizedBox(height: 30),
                    _buildLoginCard(),
                    const SizedBox(height: 25),
                    Text(
                      'YOUR JOURNEY TO BETTER WELLNESS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.lilacAsh.withValues(alpha: 0.75),
                        fontSize: 10,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ));
  }

  Widget _buildBrand() {
    return Column(
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.dustyGrape,
                AppColors.spaceIndigo,
              ],
            ),
            border: Border.all(
              color: AppColors.lilacAsh.withValues(alpha: 0.65),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.lilacAsh.withValues(alpha: 0.25),
                blurRadius: 35,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ClipOval(child: Image.asset('assets/mark.png')),
        ),
        const SizedBox(height: 18),
        const Text(
          'MigraineMate',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.parchment,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Understand. Manage. Thrive.',
          style: TextStyle(
            color: AppColors.lilacAsh,
            fontSize: 14,
            letterSpacing: 0.7,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: AppColors.dustyGrape.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.lilacAsh.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 35,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Welcome Back',
              style: TextStyle(
                color: AppColors.parchment,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sign in to continue your wellness journey.',
              style: TextStyle(
                color: AppColors.lilacAsh,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            _fieldLabel('EMAIL ADDRESS'),
            const SizedBox(height: 9),
            _buildInput(
              controller: _email,
              hint: 'Enter your email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || !value.contains('@')) {
                  return 'Please enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 21),
            _fieldLabel('PASSWORD'),
            const SizedBox(height: 9),
            _buildInput(
              controller: _password,
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _hide,
              suffix: IconButton(
                onPressed: () {
                  setState(() => _hide = !_hide);
                },
                icon: Icon(
                  _hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.dustyGrape,
                ),
              ),
              validator: (value) {
                if (value == null || value.length < 6) {
                  return 'Password must contain at least 6 characters';
                }
                return null;
              },
              onSubmitted: (_) => _login(),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _busy ? null : _forgotPassword,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.almondSilk,
                ),
                child: const Text(
                  'Forgot password?',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _AuthButton(
              label: 'SIGN IN',
              loading: _busy,
              onTap: _busy ? null : _login,
            ),
            const SizedBox(height: 25),
            const Center(
                child: Text('New to Migraine Mate?',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.parchment))),
            const SizedBox(height: 17),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
                    },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.parchment,
                side: BorderSide(
                  color: AppColors.lilacAsh.withValues(alpha: 0.55),
                ),
                padding: const EdgeInsets.symmetric(vertical: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: const Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.person_add_alt_1_rounded, size: 18),
                  SizedBox(width: 10),
                  Text(
                    'CREATE ACCOUNT',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: AppColors.parchment,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
    void Function(String)? onSubmitted,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      style: const TextStyle(
        color: AppColors.spaceIndigo,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: AppColors.dustyGrape.withValues(alpha: 0.75),
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          color: AppColors.dustyGrape,
          size: 21,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.almondSilk,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(
            color: AppColors.parchment.withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(
            color: AppColors.lilacAsh,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(
            color: Color(0xFFE6A0A0),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(
            color: Color(0xFFE6A0A0),
            width: 1.5,
          ),
        ),
        errorStyle: const TextStyle(
          color: Color(0xFFFFC2C2),
          fontSize: 11,
        ),
      ),
    );
  }
}

class _AuthButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  const _AuthButton({
    required this.label,
    required this.onTap,
    this.loading = false,
  });

  @override
  State<_AuthButton> createState() => _AuthButtonState();
}

class _AuthButtonState extends State<_AuthButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor:
          widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered && widget.onTap != null ? 1.025 : 1,
        duration: const Duration(milliseconds: 180),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.lilacAsh,
                AppColors.almondSilk,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.lilacAsh.withValues(
                  alpha: _hovered ? 0.38 : 0.20,
                ),
                blurRadius: _hovered ? 28 : 17,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: widget.onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: AppColors.spaceIndigo,
              disabledForegroundColor: AppColors.spaceIndigo,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: widget.loading
                ? const SizedBox(
                    height: 21,
                    width: 21,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.spaceIndigo,
                    ),
                  )
                : Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        widget.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
