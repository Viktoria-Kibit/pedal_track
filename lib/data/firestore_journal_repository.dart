import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../auth/auth_repository.dart';
import '../core/record_values.dart';

class Ride {
  Ride.fromForm(Map<String, String> form)
    : fields = {
        'date': _isoDate(form['date']!),
        'distanceKm': recordNumber(form['distance']!),
        'durationMinutes':
            recordNumber(form['hours'] ?? '0').toInt() * 60 +
            recordNumber(form['minutes'] ?? '0').toInt(),
        'route': form['route'] ?? '',
        'notes': form['notes'] ?? '',
      };

  final Map<String, Object?> fields;

  static Map<String, String> toForm(String id, Map<String, dynamic> fields) {
    final duration = fields['durationMinutes'] as int;
    return {
      'id': id,
      'date': fields['date'] as String,
      'distance': "${(fields['distanceKm'] as num).toStringAsFixed(1)} km",
      'hours': '${duration ~/ 60}',
      'minutes': '${duration % 60}',
      'duration': '${duration ~/ 60}h ${duration % 60}m',
      'route': fields['route'] as String? ?? '',
      'notes': fields['notes'] as String? ?? '',
    };
  }
}

class Repair {
  Repair.fromForm(Map<String, String> form)
    : fields = {
        'date': _isoDate(form['date']!),
        'title': form['title']!,
        'costUsd': recordNumber(form['cost']!),
        'mileageKm': recordNumber(form['mileage']!),
        'notes': form['notes'] ?? '',
        if (form['photoUrl'] != null) 'photoUrl': form['photoUrl'],
      };

  final Map<String, Object?> fields;

  static Map<String, String> toForm(String id, Map<String, dynamic> fields) => {
    'id': id,
    'date': fields['date'] as String,
    'title': fields['title'] as String,
    'cost': "\$${(fields['costUsd'] as num).toStringAsFixed(2)}",
    'mileage': "${(fields['mileageKm'] as num).toStringAsFixed(1)} km",
    'notes': fields['notes'] as String? ?? '',
    if (fields['photoUrl'] case final String url) 'photoUrl': url,
  };
}

String _isoDate(String input) =>
    DateFormat('yyyy-MM-dd').format(recordDate(input));

class FirestoreJournalRepository {
  FirestoreJournalRepository(this.db, this.uid);

  final FirebaseFirestore db;
  final String uid;

  DocumentReference<Map<String, dynamic>> get _user =>
      db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _records(bool repair) =>
      _user.collection(repair ? 'repairs' : 'rides');

  Future<void> saveProfile(Account account) => _user.set({
    'email': account.email,
    'name': account.name,
    'photoUrl': account.photoUrl,
  }, SetOptions(merge: true));

  Future<List<Map<String, String>>> read(bool repair) async {
    final snapshot = await _records(repair).get();
    final decode = repair ? Repair.toForm : Ride.toForm;
    return snapshot.docs.map((doc) => decode(doc.id, doc.data())).toList();
  }

  String newId(bool repair) => _records(repair).doc().id;

  Future<Map<String, String>> save(
    bool repair,
    String id,
    Map<String, String> form, {
    required bool editing,
  }) async {
    final ref = _records(repair).doc(id);
    final fields = repair
        ? Repair.fromForm(form).fields
        : Ride.fromForm(form).fields;
    if (editing) {
      await ref.update(fields);
    } else {
      await ref.set(fields);
    }
    return (repair ? Repair.toForm : Ride.toForm)(id, fields);
  }

  Future<void> delete(bool repair, String id) =>
      _records(repair).doc(id).delete();
}

class PhotoRepository {
  PhotoRepository(this.storage, this.uid);

  final FirebaseStorage storage;
  final String uid;

  Future<String> upload(XFile file, {String? repairId}) async {
    const maxBytes = 5 * 1024 * 1024;
    if (await file.length() > maxBytes) {
      throw const FormatException('Choose an image up to 5 MB.');
    }
    final bytes = await file.readAsBytes();
    final type = _imageType(bytes);
    final folder = repairId == null ? 'profile' : 'repairs/$repairId';
    final extension = type == 'image/png' ? 'png' : 'jpg';
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final ref = storage.ref('users/$uid/$folder/$stamp.$extension');
    await ref.putData(bytes, SettableMetadata(contentType: type));
    return ref.getDownloadURL();
  }

  String _imageType(Uint8List bytes) {
    const png = [137, 80, 78, 71, 13, 10, 26, 10];
    if (bytes.length >= png.length &&
        png.asMap().entries.every((entry) => bytes[entry.key] == entry.value)) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255) {
      return 'image/jpeg';
    }
    throw const FormatException('Choose a JPEG or PNG image.');
  }
}
