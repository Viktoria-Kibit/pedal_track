import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/pick_photo.dart';
import '../state/journal_model.dart';

import '../auth/auth_repository.dart';
import '../auth/validators.dart';
import '../core/widgets/custom_button.dart';
import '../core/widgets/custom_textfield.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.repository,
    required this.account,
    this.sendTestError,
  });

  final AuthRepository repository;
  final Account account;
  final Future<void> Function()? sendTestError;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.account.name ?? '');
  late final _photo = TextEditingController(
    text: widget.account.photoUrl ?? '',
  );
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  String? _previewUrl;
  XFile? _pickedPhoto;
  String? _error;
  bool _busy = false;
  bool _testSent = false;

  @override
  void dispose() {
    _name.dispose();
    _photo.dispose();
    _oldPassword.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? success,
    required String failure,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted && success != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : authError(error, fallback: failure),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choosePhoto() async {
    await _run(() async {
      final photo = await pickPhoto(context);
      if (mounted && photo != null) {
        setState(() => _pickedPhoto = photo);
      }
    }, failure: 'Could not select a photo.');
  }

  Future<void> _saveProfile() async {
    if (_busy || !_profileKey.currentState!.validate()) return;
    final journal = context.read<JournalModel>();
    final photo = _photo.text.trim();
    await _run(
      () async {
        final savedUrl = await journal.saveProfile(
          widget.repository,
          widget.account,
          _name.text.trim(),
          photo.isEmpty ? null : photo,
          photo: _pickedPhoto,
        );
        if (mounted) {
          setState(() {
            _photo.text = savedUrl ?? '';
            _pickedPhoto = null;
            _previewUrl = null;
          });
        }
      },
      success: 'Profile updated.',
      failure: 'Could not update the profile. Try again.',
    );
  }

  Future<void> _changePassword() async {
    if (_busy || !_passwordKey.currentState!.validate()) return;
    await _run(
      () async {
        await widget.repository.changePassword(
          _oldPassword.text,
          _newPassword.text,
        );
        if (mounted) {
          _oldPassword.clear();
          _newPassword.clear();
        }
      },
      success: 'Password updated.',
      failure: 'Could not change your password. Check the current password and try again.',
    );
  }

  Widget _avatar(String? url) {
    const fallback = Icon(Icons.person, color: Colors.white, size: 48);
    return CircleAvatar(
      radius: 40,
      backgroundColor: const Color(0xFFE0E0E0),
      child: url == null || url.isEmpty
          ? fallback
          : ClipOval(
              child: Image.network(
                url,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => fallback,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final sendTestError = widget.sendTestError;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFF6B00),
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: _pickedPhoto == null
                        ? _avatar(_previewUrl ?? account.photoUrl)
                        : ClipOval(
                            child: Image.file(
                              File(_pickedPhoto!.path),
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                account.name ?? 'Cyclist',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(account.email, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 12),
              ],
              Form(
                key: _profileKey,
                child: Column(
                  children: [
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
                    CustomTextField(
                      label: 'Photo URL',
                      hint: 'https://example.com/avatar.jpg',
                      prefixIcon: Icons.image_outlined,
                      controller: _photo,
                      enabled: !_busy,
                      keyboardType: TextInputType.url,
                      validator: validatePhotoUrl,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy
                            ? null
                            : () {
                                if (!_profileKey.currentState!.validate()) {
                                  return;
                                }
                                setState(
                                  () => _previewUrl = _photo.text.trim(),
                                );
                              },
                        child: const Text('Preview photo'),
                      ),
                    ),
                    if (context.read<JournalModel>().photos != null)
                      TextButton.icon(
                        onPressed: _busy ? null : _choosePhoto,
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: const Text('Choose profile photo'),
                      ),
                    CustomButton(
                      text: 'Save profile',
                      onPressed: _busy ? null : _saveProfile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'CHANGE PASSWORD',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Form(
                key: _passwordKey,
                child: Column(
                  children: [
                    CustomTextField(
                      label: 'Current Password',
                      hint: '••••••••',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      controller: _oldPassword,
                      enabled: !_busy,
                      validator: (value) =>
                          requiredValue(value, 'Enter your current password.'),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'New Password',
                      hint: '••••••••',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      controller: _newPassword,
                      enabled: !_busy,
                      validator: validateNewPassword,
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      text: 'Change password',
                      onPressed: _busy ? null : _changePassword,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run(
                        widget.repository.signOut,
                        failure: 'Could not sign out. Try again.',
                      ),
                child: const Text('Sign out'),
              ),
              if (sendTestError != null)
                TextButton(
                  onPressed: _busy || _testSent
                      ? null
                      : () => _run(
                          () async {
                            await sendTestError();
                            if (mounted) setState(() => _testSent = true);
                          },
                          success: 'Test error recorded. Restart the app and check Crashlytics.',
                          failure: 'Could not record the test error.',
                        ),
                  child: const Text('Record Crashlytics test error'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
