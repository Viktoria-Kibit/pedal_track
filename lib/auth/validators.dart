String? requiredValue(String? value, String message) =>
    value == null || value.trim().isEmpty ? message : null;

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
      ? null
      : 'Enter a valid email address.';
}

String? validateNewPassword(String? value) =>
    (value?.length ?? 0) < 6 ? 'Use at least 6 characters.' : null;

String? validatePhotoUrl(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final url = Uri.tryParse(text);
  return url != null &&
          url.scheme == 'https' &&
          url.host.isNotEmpty &&
          url.userInfo.isEmpty
      ? null
      : 'Enter an HTTPS image link.';
}
