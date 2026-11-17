import 'dart:async';

import 'package:flutter/material.dart';

import '../auth/auth_repository.dart';
import '../auth/validators.dart';
import '../core/widgets/custom_button.dart';
import '../core/widgets/custom_textfield.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.repository,
    this.onAuth,
    this.onBusyChanged,
  });
  final AuthRepository repository;
  final void Function(bool registered)? onAuth;
  final ValueChanged<bool>? onBusyChanged;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = _email.text.trim();
    final password = _password.text;
    final registered = _register;
    final onAuth = widget.onAuth;
    final onBusyChanged = widget.onBusyChanged;
    onBusyChanged?.call(true);
    try {
      if (registered) {
        await widget.repository.signUp(_name.text.trim(), email, password);
      } else {
        await widget.repository.signIn(email, password);
      }
      onAuth?.call(registered);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = authError(
            error,
            fallback: 'Could not continue. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        onBusyChanged?.call(false);
      }
    }
  }

  void _toggleMode() {
    _formKey.currentState!.reset();
    _name.clear();
    _password.clear();
    _confirm.clear();
    setState(() {
      _register = !_register;
      _error = null;
    });
  }

  Future<void> _showPasswordReset() async {
    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PasswordResetDialog(
        repository: widget.repository,
        initialEmail: _email.text.trim(),
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If this address has an account, check your inbox for a reset link.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF6D00),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.directions_bike,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'PedalTrack',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text('Your ultimate cycling companion'),
                    const SizedBox(height: 32),
                    if (_register) ...[
                      CustomTextField(
                        label: 'Full Name',
                        hint: 'Alex Mercer',
                        prefixIcon: Icons.person_outline,
                        controller: _name,
                        enabled: !_busy,
                        validator: (value) =>
                            requiredValue(value, 'Enter your name.'),
                      ),
                      const SizedBox(height: 16),
                    ],
                    CustomTextField(
                      label: 'Email Address',
                      hint: 'alex@example.com',
                      prefixIcon: Icons.email_outlined,
                      controller: _email,
                      enabled: !_busy,
                      keyboardType: TextInputType.emailAddress,
                      validator: validateEmail,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Password',
                      hint: '••••••••',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      controller: _password,
                      enabled: !_busy,
                      validator: _register
                          ? validateNewPassword
                          : (value) =>
                                requiredValue(value, 'Enter your password.'),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: 'Confirm Password',
                        hint: '••••••••',
                        prefixIcon: Icons.lock_outline,
                        isPassword: true,
                        controller: _confirm,
                        enabled: !_busy,
                        validator: (value) => value == _password.text
                            ? null
                            : 'Passwords do not match.',
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_busy) const LinearProgressIndicator(),
                    CustomButton(
                      text: _register ? 'Register' : 'Login',
                      onPressed: _busy ? null : _submit,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _busy ? null : _toggleMode,
                      child: Text(
                        _register
                            ? 'Already have an account?'
                            : "Don't have an account?",
                      ),
                    ),
                    if (!_register)
                      TextButton(
                        onPressed: _busy ? null : _showPasswordReset,
                        child: const Text('Forgot password?'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({
    required this.repository,
    required this.initialEmail,
  });
  final AuthRepository repository;
  final String initialEmail;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.resetPassword(_email.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = authError(
          error,
          fallback: 'Could not send a reset link. Try again.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF6B00);

    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        constraints: const BoxConstraints(maxWidth: 440),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFFFFF1E6),
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(Icons.lock_reset, color: accent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Reset password',
                    style: TextStyle(
                      color: Color(0xFF1C1B1F),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter the email address associated with your account.',
                    style: TextStyle(color: Color(0xFF49454F), fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  CustomTextField(
                    label: 'Email Address',
                    hint: 'alex@example.com',
                    prefixIcon: Icons.email_outlined,
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => unawaited(_submit()),
                    validator: validateEmail,
                    autocorrect: false,
                  ),
                  if (_busy) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(color: accent),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  CustomButton(
                    text: 'Send reset link',
                    onPressed: _busy ? null : _submit,
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(foregroundColor: accent),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
