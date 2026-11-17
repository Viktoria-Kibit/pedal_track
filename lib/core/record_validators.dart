String? requiredRecordValue(String? value, String message) =>
    value == null || value.trim().isEmpty ? message : null;

String? validateRecordNumber(
  String? value, {
  String? unit,
  double minimum = 0,
  double? maximum,
  bool optional = false,
  bool whole = false,
}) {
  var text = value?.trim() ?? '';
  if (text.isEmpty) return optional ? null : 'Enter a value.';
  if (unit != null && text.endsWith(unit)) {
    text = text.substring(0, text.length - unit.length).trim();
  }
  if (!RegExp(r'^(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d+)?$').hasMatch(text)) {
    return 'Enter a number.';
  }
  final number = double.tryParse(text.replaceAll(',', ''));
  if (number == null || !number.isFinite || (whole && number % 1 != 0)) {
    return whole ? 'Enter a whole number.' : 'Enter a number.';
  }
  if (number < minimum) return 'Must be at least ${minimum.toString()}.';
  if (maximum != null && number > maximum) {
    return 'Must be at most ${maximum.toInt()}.';
  }
  return null;
}
