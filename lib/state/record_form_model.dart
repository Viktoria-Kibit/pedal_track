import 'package:flutter/foundation.dart';

class RecordFormModel extends ChangeNotifier {
  bool busy = false;
  String? error;
  bool _disposed = false;

  void showError(String message) {
    error = message;
    if (!_disposed) notifyListeners();
  }

  Future<bool> run(Future<void> Function() operation) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } catch (exception) {
      showError(
        exception is FormatException
            ? exception.message
            : 'Could not save changes. Try again.',
      );
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
