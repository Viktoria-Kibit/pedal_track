import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../auth/auth_repository.dart';
import '../core/record_values.dart';
import '../data/firestore_journal_repository.dart';
import '../data/journal_storage.dart';
import '../data/photo_repository.dart';

export '../core/record_values.dart';

class JournalModel extends ChangeNotifier {
  JournalModel(this.storage) : cloud = null, photos = null, account = null;

  JournalModel.cloud(this.cloud, this.photos, this.account) : storage = null;

  final JournalStorage? storage;
  final FirestoreJournalRepository? cloud;
  final PhotoRepository? photos;
  final Account? account;
  bool _profileSynced = false;
  List<Map<String, String>> _rides = [];
  List<Map<String, String>> _repairs = [];
  bool loading = true;
  bool saving = false;
  String? error;
  bool _disposed = false;

  List<Map<String, String>> get rides => _sorted(_rides);
  List<Map<String, String>> get repairs => _sorted(_repairs);

  List<Map<String, String>> _sorted(List<Map<String, String>> source) {
    final result = source
        .map((record) => Map<String, String>.unmodifiable(record))
        .toList();
    result.sort(
      (a, b) => recordDate(b['date']!).compareTo(recordDate(a['date']!)),
    );
    return List.unmodifiable(result);
  }

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final remote = cloud;
      if (remote != null) {
        if (!_profileSynced && account != null) {
          _profileSynced = true;
          remote.saveProfile(account!).catchError((Object error) {
            _profileSynced = false;
            debugPrint('Profile sync failed: $error');
          });
        }
        final lists = await Future.wait([
          remote.read(false),
          remote.read(true),
        ]);
        _rides = lists[0];
        _repairs = lists[1];
        return;
      }
      final local = storage!;
      final data = await local.load();
      if (data == null) {
        _rides = _seed(_initialRides, 'ride');
        _repairs = _seed(_initialRepairs, 'repair');
        await local.save({'rides': _rides, 'repairs': _repairs});
      } else {
        _rides = _decode(data['rides']);
        _repairs = _decode(data['repairs']);
      }
    } catch (_) {
      error = 'Could not load the journal. Tap Retry.';
    } finally {
      loading = false;
      _notify();
    }
  }

  List<Map<String, String>> _decode(dynamic records) {
    return (records as List).map((value) {
      final record = Map<String, String>.from(value as Map);
      recordDate(record['date']!);
      return record;
    }).toList();
  }

  List<Map<String, String>> _seed(
    List<Map<String, String>> records,
    String prefix,
  ) => List.generate(
    records.length,
    (index) => {...records[index], 'id': '$prefix-$index'},
  );

  Future<void> saveRecord(
    bool repair,
    Map<String, String> record, {
    XFile? photo,
  }) async {
    final remote = cloud;
    if (remote != null) {
      final existingId = record['id'];
      final id = existingId ?? remote.newId(repair);
      await _cloudMutation(repair, (records) async {
        final form = {...record};
        if (repair && photo != null) {
          form['photoUrl'] = await photos!.upload(photo, repairId: id);
        }
        final saved = await remote.save(
          repair,
          id,
          form,
          editing: existingId != null,
        );
        records.removeWhere((item) => item['id'] == id);
        records.add(saved);
      });
      return;
    }
    final records = List<Map<String, String>>.of(repair ? _repairs : _rides);
    final id = record['id'];
    final index = records.indexWhere((item) => item['id'] == id);
    if (id != null && index < 0) throw StateError('This record was removed.');
    final saved = {
      ...record,
      'id': id ?? DateTime.now().microsecondsSinceEpoch.toString(),
    };
    if (index < 0) {
      records.add(saved);
    } else {
      records[index] = saved;
    }
    await _commit(repair, records);
  }

  Future<void> deleteRecord(bool repair, String id) async {
    final remote = cloud;
    if (remote != null) {
      await _cloudMutation(repair, (records) async {
        await remote.delete(repair, id);
        records.removeWhere((item) => item['id'] == id);
      });
      return;
    }
    final records = (repair ? _repairs : _rides)
        .where((item) => item['id'] != id)
        .toList();
    await _commit(repair, records);
  }

  Future<String?> saveProfile(
    AuthRepository auth,
    Account current,
    String name,
    String? url, {
    XFile? photo,
  }) async {
    final photoUrl = photo == null ? url : await photos!.upload(photo);
    await auth.updateProfile(name, photoUrl);
    await cloud?.saveProfile(
      Account(
        id: current.id,
        email: current.email,
        name: name,
        photoUrl: photoUrl,
      ),
    );
    return photoUrl;
  }

  Future<void> _cloudMutation(
    bool repair,
    Future<void> Function(List<Map<String, String>>) change,
  ) async {
    if (loading || saving || error != null) {
      throw StateError('Journal is unavailable.');
    }
    saving = true;
    _notify();
    try {
      final records = List<Map<String, String>>.of(repair ? _repairs : _rides);
      await change(records);
      if (repair) {
        _repairs = records;
      } else {
        _rides = records;
      }
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<void> _commit(bool repair, List<Map<String, String>> records) async {
    if (loading || saving || error != null) {
      throw StateError('Journal is unavailable.');
    }
    saving = true;
    _notify();
    try {
      final rides = repair ? _rides : records;
      final repairs = repair ? records : _repairs;
      await storage!.save({'rides': rides, 'repairs': repairs});
      _rides = rides;
      _repairs = repairs;
    } finally {
      saving = false;
      _notify();
    }
  }

  double get totalDistance =>
      _rides.fold(0, (sum, item) => sum + recordNumber(item['distance']!));
  double get longestRide => _rides.fold(0, (longest, item) {
    final distance = recordNumber(item['distance']!);
    return distance > longest ? distance : longest;
  });
  double get averageSpeed {
    final minutes = _rides.fold<double>(
      0,
      (sum, item) =>
          sum +
          recordNumber(item['hours'] ?? '0') * 60 +
          recordNumber(item['minutes'] ?? '0'),
    );
    return minutes == 0 ? 0 : totalDistance / (minutes / 60);
  }

  double get weekDistance {
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return _rides
        .where((item) {
          final date = recordDate(item['date']!);
          return !date.isBefore(monday) &&
              date.isBefore(monday.add(const Duration(days: 7)));
        })
        .fold(0, (sum, item) => sum + recordNumber(item['distance']!));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static const _initialRides = [
    {
      'date': 'Sep 28, 2026',
      'distance': '45.2 km',
      'duration': '2h 15m',
      'hours': '2 h',
      'minutes': '15 min',
      'notes': 'Great morning ride along the river side',
    },
    {
      'date': 'Sep 25, 2026',
      'distance': '32.1 km',
      'duration': '1h 38m',
      'hours': '1 h',
      'minutes': '38 min',
      'notes': 'Evening sprint with friends',
    },
    {
      'date': 'Sep 22, 2026',
      'distance': '18.5 km',
      'duration': '55m',
      'hours': '0 h',
      'minutes': '55 min',
      'notes': 'Short commute to university',
    },
    {
      'date': 'Sep 19, 2026',
      'distance': '50.0 km',
      'duration': '2h 40m',
      'hours': '2 h',
      'minutes': '40 min',
      'notes': 'Weekend long distance ride',
    },
  ];
  static const _initialRepairs = [
    {
      'title': 'Chain Replacement',
      'date': 'Sep 29, 2026',
      'cost': '\$45.00',
      'mileage': '1,250 km',
      'notes': 'Replaced old chain with KMC X10',
    },
    {
      'title': 'New Brake Pads',
      'date': 'Sep 22, 2026',
      'cost': '\$28.00',
      'mileage': '1,180 km',
      'notes': 'Front and rear brake pads replaced',
    },
    {
      'title': 'Rear Tire Replacement',
      'date': 'Sep 15, 2026',
      'cost': '\$52.00',
      'mileage': '1,095 km',
      'notes': 'Installed Continental Grand Prix 5000',
    },
    {
      'title': 'Drivetrain Tune-Up',
      'date': 'Sep 8, 2026',
      'cost': '\$35.00',
      'mileage': '980 km',
      'notes': 'Cleaned cassette, derailleurs, and lubricated chain',
    },
  ];
}
