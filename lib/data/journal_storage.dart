import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class JournalStorage {
  JournalStorage(this.userId);
  final String userId;
  String get _key => 'pedaltrack.journal.v1.$userId';

  Future<Map<String, dynamic>?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final json = preferences.getString(_key);
    return json == null ? null : jsonDecode(json) as Map<String, dynamic>;
  }

  Future<void> save(Map<String, dynamic> data) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(_key, jsonEncode(data))) {
      throw StateError('Could not save the journal on this device.');
    }
  }
}
