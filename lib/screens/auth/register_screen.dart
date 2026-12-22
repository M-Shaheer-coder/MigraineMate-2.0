import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/aurora_background.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _busy = false;
  bool _hide = true;
  bool _hideConfirm = true;

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      await AuthService().register(
        _name.text.trim(),
        _email.text.trim(),
        _password.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created successfully. Please sign in.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not create account. Check your details and try again.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Theme(
      data: AppTheme.dark,
      child: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.parchment,
                      ),
                    ),
                    const Expanded(
                        child: Text(
                      'CREATE ACCOUNT',
                      style: TextStyle(
                        color: AppColors.parchment,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    )),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 15, 22, 30),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        children: [
                          _buildBrand(),
                          const SizedBox(height: 28),
                          _buildRegisterCard(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  Widget _buildBrand() {
    return Column(
      children: [
        Container(
          width: 86,
          height: 86,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [
                AppColors.dustyGrape,
                AppColors.spaceIndigo,
              ],
            ),
            border: Border.all(
              color: AppColors.lilacAsh.withValues(alpha: 0.6),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.lilacAsh.withValues(alpha: 0.2),
                blurRadius: 25,
                spreadRadius: 3,
              ),
            ],
          ),
          child: ClipOval(child: Image.asset('assets/mark.png')),
        ),
        const SizedBox(height: 13),
        const Text(
          'Join MigraineMate',
          style: TextStyle(
            color: AppColors.parchment,
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your personal wellness space starts here.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.lilacAsh,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.dustyGrape.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.lilacAsh.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Create Your Account',
              style: TextStyle(
                color: AppColors.parchment,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'A little more understanding, one day at a time.',
              style: TextStyle(
                color: AppColors.lilacAsh,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 25),
            _label('FULL NAME'),
            const SizedBox(height: 8),
            _input(
              controller: _name,
              hint: 'Enter your full name',
              icon: Icons.person_outline_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your name';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            _label('EMAIL ADDRESS'),
            const SizedBox(height: 8),
            _input(
              controller: _email,
              hint: 'Enter your email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || !value.contains('@')) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            _label('PASSWORD'),
            const SizedBox(height: 8),
            _input(
              controller: _password,
              hint: 'Create a password',
              icon: Icons.lock_outline_rounded,
              obscureText: _hide,
              suffix: IconButton(
                onPressed: () => setState(() => _hide = !_hide),
                icon: Icon(
                  _hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.dustyGrape,
                ),
              ),
              validator: (value) {
                if (value == null || value.length < 8) {
                  return 'Use at least 8 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            _label('CONFIRM PASSWORD'),
            const SizedBox(height: 8),
            _input(
              controller: _confirm,
              hint: 'Enter your password again',
              icon: Icons.verified_user_outlined,
              obscureText: _hideConfirm,
              suffix: IconButton(
                onPressed: () {
                  setState(() => _hideConfirm = !_hideConfirm);
                },
                icon: Icon(
                  _hideConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.dustyGrape,
                ),
              ),
              validator: (value) {
                if (value != _password.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: 27),
            _RegisterButton(
              loading: _busy,
              onTap: _busy ? null : _register,
            ),
            const SizedBox(height: 19),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: const Text(
                  'Already have an account? Sign in',
                  style: TextStyle(
                    color: AppColors.parchment,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String value) {
    return Text(
      value,
      style: const TextStyle(
        color: AppColors.parchment,
        fontSize: 10,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: const TextStyle(
        color: AppColors.spaceIndigo,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: AppColors.dustyGrape.withValues(alpha: 0.75),
          fontSize: 12,
        ),
        prefixIcon: Icon(
          icon,
          color: AppColors.dustyGrape,
          size: 20,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.almondSilk,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: AppColors.parchment.withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.lilacAsh,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFE6A0A0),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFE6A0A0),
            width: 1.5,
          ),
        ),
        errorStyle: const TextStyle(
          color: Color(0xFFFFC2C2),
          fontSize: 10,
        ),
      ),
    );
  }
}

class _RegisterButton extends StatefulWidget {
  final VoidCallback? onTap;
  final bool loading;

  const _RegisterButton({
    required this.onTap,
    required this.loading,
  });

  @override
  State<_RegisterButton> createState() => _RegisterButtonState();
}

class _RegisterButtonState extends State<_RegisterButton> {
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
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            gradient: const LinearGradient(
              colors: [
                AppColors.lilacAsh,
                AppColors.almondSilk,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.lilacAsh.withValues(alpha: 0.22),
                blurRadius: _hovered ? 27 : 17,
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
                borderRadius: BorderRadius.circular(17),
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
                : const Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'CREATE MY ACCOUNT',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(width: 10),
                      Icon(Icons.arrow_forward_rounded, size: 19),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
