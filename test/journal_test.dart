import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pedal_track/data/journal_storage.dart';
import 'package:pedal_track/state/journal_model.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'CRUD persists across reload, preserves empty lists and isolates users',
    () async {
      final journal = JournalModel(JournalStorage('alice'));
      await journal.load();
      expect(journal.error, isNull);
      final initialTotal = journal.totalDistance;
      await journal.saveRecord(false, {
        'date': '2026-11-26',
        'distance': '10',
        'hours': '0',
        'minutes': '30',
        'duration': '0h 30m',
        'notes': 'Test ride',
      });
      expect(journal.totalDistance, initialTotal + 10);
      final added = journal.rides.firstWhere(
        (ride) => ride['notes'] == 'Test ride',
      );
      await journal.saveRecord(false, {...added, 'distance': '20'});
      final reloaded = JournalModel(JournalStorage('alice'));
      await reloaded.load();
      expect(reloaded.totalDistance, initialTotal + 20);
      for (final ride in reloaded.rides) {
        await reloaded.deleteRecord(false, ride['id']!);
      }
      final empty = JournalModel(JournalStorage('alice'));
      await empty.load();
      expect(empty.rides, isEmpty);
      final other = JournalModel(JournalStorage('bob'));
      await other.load();
      expect(other.rides, isNotEmpty);
      final repair = other.repairs.first;
      await other.saveRecord(true, {...repair, 'title': 'Updated repair'});
      expect(
        other.repairs.any((item) => item['title'] == 'Updated repair'),
        isTrue,
      );
      await other.deleteRecord(true, repair['id']!);
      expect(other.repairs.any((item) => item['id'] == repair['id']), isFalse);
    },
  );
}
