import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  StorageService._();
  static final instance = StorageService._();

  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadBytes({
    required String folder,
    required String userId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    final ref = _storage.ref('$folder/$userId/$fileName');
    await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return ref.getDownloadURL();
  }

  Future<void> deleteByUrl(String url) => _storage.refFromURL(url).delete();
}
