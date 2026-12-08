import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class PhotoRepository {
  PhotoRepository(this.auth, this.uid, this.endpoint);

  final FirebaseAuth auth;
  final String uid;
  final Uri endpoint;

  Future<String> upload(XFile file, {String? repairId}) async {
    const maxBytes = 5 * 1024 * 1024;
    if (await file.length() > maxBytes) {
      throw const FormatException('Choose an image up to 5 MB.');
    }
    final bytes = await file.readAsBytes();
    final type = _imageType(bytes);
    final user = auth.currentUser;
    final token = user?.uid == uid ? await user?.getIdToken() : null;
    if (token == null) throw StateError('Sign in to upload photos.');

    final url = repairId == null
        ? endpoint
        : endpoint.replace(queryParameters: {'repairId': repairId});
    final response = await http
        .post(
          url,
          headers: {'Authorization': 'Bearer $token', 'Content-Type': type},
          body: bytes,
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 201) {
      throw StateError('Could not upload photo (${response.statusCode}).');
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    final uploaded = Uri.tryParse(result['url'] as String? ?? '');
    if (uploaded == null ||
        uploaded.scheme != 'https' ||
        uploaded.host != endpoint.host ||
        !uploaded.path.startsWith(
          '/storage/v1/object/public/pedaltrack-photos/',
        )) {
      throw const FormatException('Storage returned an invalid photo URL.');
    }
    return uploaded.toString();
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
