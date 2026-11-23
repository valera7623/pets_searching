import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/backend/photo_bytes.dart';

class ApiPhotoStorage {
  const ApiPhotoStorage({this.client = const ApiClient()});

  final ApiClient client;

  Future<String> upload({required String path, required String source}) async {
    if (!AppBackend.isReady) return source;
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return source;
    }
    final bytes = await readPhotoBytes(source);
    if (bytes == null || bytes.isEmpty) return source;
    final uploaded = await client.uploadBytes(bytes);
    return uploaded['url'] as String? ?? source;
  }
}
