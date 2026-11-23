import 'package:searching_for_pets/core/backend/firebase_bootstrap.dart';
import 'package:searching_for_pets/core/backend/photo_bytes.dart';
import 'package:searching_for_pets/core/backend/photo_upload_stub.dart'
    if (dart.library.io) 'package:searching_for_pets/core/backend/photo_upload_io.dart';

class FirebasePhotoStorage {
  const FirebasePhotoStorage();

  Future<String> upload({required String path, required String source}) async {
    if (!FirebaseBootstrap.isReady) return source;
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return source;
    }
    final bytes = await readPhotoBytes(source);
    if (bytes == null || bytes.isEmpty) return source;
    final uploaded = await uploadPhotoBytes(path: path, bytes: bytes);
    return uploaded ?? source;
  }
}
