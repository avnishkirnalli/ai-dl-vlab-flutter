import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';

/// Email & Password authentication screen backed by Supabase Auth.
///
/// Only Email/Password is presented because OAuth/social providers (Google,
/// GitHub, Apple, phone, anonymous, passkeys) are disabled on the project.
class AuthScreen extends StatefulWidget {
  final bool initialRegister;
  const AuthScreen({super.key, this.initialRegister = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late bool _isRegister = widget.initialRegister;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _localError;
  String? _localSuccess;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _switchMode(bool register) {
    final auth = AuthScope.maybeOf(context);
    auth?.clearMessages();
    setState(() {
      _isRegister = register;
      _localError = null;
      _localSuccess = null;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _localError = null;
      _localSuccess = null;
    });
    if (!_formKey.currentState!.validate()) return;

    final auth = AuthScope.of(context);
    if (!auth.isConfigured) {
      setState(() {
        _localError = 'Supabase is not configured in this build.';
      });
      return;
    }

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (_isRegister) {
      final res = await auth.signUp(
        fullName: _nameCtrl.text.trim(),
        email: email,
        password: password,
      );
      if (!mounted) return;
      if (res.success) {
        if (res.needsEmailConfirmation) {
          setState(() {
            _localSuccess =
                'Account created! Please check your email to confirm your account, then sign in.';
          });
        } else {
          Navigator.of(context).pop(true);
        }
      }
    } else {
      final ok = await auth.signIn(email: email, password: password);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final loading = auth?.isLoading ?? false;
    final error = _localError ?? auth?.errorMessage;
    final success = _localSuccess ?? auth?.infoMessage;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(_isRegister ? 'Create Account' : 'Sign In'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.line),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14800000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.maroon,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _isRegister
                                ? Icons.person_add_alt_1_rounded
                                : Icons.lock_outline_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'SPIT · AI-DL VIRTUAL LAB',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: AppColors.maroon,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegister ? 'Create your account' : 'Welcome back',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegister
                            ? 'Set up a learner profile using your email and password.'
                            : 'Sign in with your email and password to access your profile.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (error != null && error.isNotEmpty) ...[
                        _BannerBox(
                          text: error,
                          background: AppColors.wrongBg,
                          foreground: AppColors.wrong,
                          icon: Icons.error_outline_rounded,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (success != null &&
                          success.isNotEmpty &&
                          (error == null || error.isEmpty)) ...[
                        _BannerBox(
                          text: success,
                          background: AppColors.rightBg,
                          foreground: AppColors.right,
                          icon: Icons.check_circle_outline_rounded,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_isRegister) ...[
                        TextFormField(
                          controller: _nameCtrl,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          decoration: _inputDecoration(
                            label: 'Full Name',
                            hint: 'Your name',
                            icon: Icons.person_outline_rounded,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Please enter your name.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: _inputDecoration(
                          label: 'Email',
                          hint: 'you@example.com',
                          icon: Icons.email_outlined,
                        ),
                        validator: (v) {
                          final val = v?.trim() ?? '';
                          if (val.isEmpty) return 'Please enter your email.';
                          if (!val.contains('@') || !val.contains('.')) {
                            return 'Enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        textInputAction:
                            _isRegister ? TextInputAction.next : TextInputAction.done,
                        autofillHints: [
                          _isRegister
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        onFieldSubmitted: (_) {
                          if (!_isRegister && !loading) _submit();
                        },
                        decoration: _inputDecoration(
                          label: 'Password',
                          hint: 'At least 8 characters',
                          icon: Icons.lock_outline_rounded,
                          suffix: IconButton(
                            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.length < 8) {
                            return 'Password must be at least 8 characters.';
                          }
                          return null;
                        },
                      ),
                      if (_isRegister) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmCtrl,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.newPassword],
                          onFieldSubmitted: (_) {
                            if (!loading) _submit();
                          },
                          decoration: _inputDecoration(
                            label: 'Confirm Password',
                            hint: 'Repeat your password',
                            icon: Icons.lock_reset_rounded,
                            suffix: IconButton(
                              tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                          validator: (v) {
                            if (v != _passwordCtrl.text) {
                              return 'Passwords do not match.';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: loading ? null : _submit,
                        child: loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_isRegister ? 'Create Account' : 'Sign In'),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            _isRegister
                                ? 'Already have an account?'
                                : 'New to the lab?',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.muted,
                            ),
                          ),
                          TextButton(
                            onPressed:
                                loading ? null : () => _switchMode(!_isRegister),
                            child: Text(
                              _isRegister ? 'Sign In' : 'Create Account',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.maroon,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      const Text(
                        'Authenticated via Supabase Auth (Email & Password). Your role is managed by your institution.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.maroon, width: 1.6),
      ),
    );
  }
}

class _BannerBox extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final IconData icon;

  const _BannerBox({
    required this.text,
    required this.background,
    required this.foreground,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: foreground,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
