import 'package:intl/intl.dart';

DateTime recordDate(String value) {
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    return DateFormat('yyyy-MM-dd').parseStrict(value);
  }
  return DateFormat('MMM d, yyyy', 'en_US').parseStrict(value);
}

String? validateRecordDate(String? value) {
  try {
    recordDate(value?.trim() ?? '');
    return null;
  } catch (_) {
    return 'Use YYYY-MM-DD or Sep 29, 2026.';
  }
}

double recordNumber(String value) =>
    double.parse(value.replaceAll(RegExp(r'[^0-9.]'), ''));
