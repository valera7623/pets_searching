import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

Future<String?> uploadPhotoBytes({
  required String path,
  required List<int> bytes,
}) async {
  if (Firebase.apps.isEmpty) return null;
  final bucket = Firebase.app().options.storageBucket;
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (bucket == null || bucket.isEmpty || token == null) return null;

  final encodedName = Uri.encodeComponent(path);
  final uri = Uri.parse(
    'https://firebasestorage.googleapis.com/v0/b/$bucket/o'
    '?uploadType=media&name=$encodedName',
  );
  final client = HttpClient();
  try {
    final request = await client.postUrl(uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Firebase $token');
    request.headers.set(HttpHeaders.contentTypeHeader, 'image/jpeg');
    request.add(bytes);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }
    final json = jsonDecode(body);
    if (json is! Map<String, dynamic>) return null;
    final downloadToken = (json['downloadTokens'] as String?)?.split(',').first;
    final name = json['name'] as String? ?? path;
    if (downloadToken == null || downloadToken.isEmpty) return null;
    return 'https://firebasestorage.googleapis.com/v0/b/$bucket/o/'
        '${Uri.encodeComponent(name)}?alt=media&token=$downloadToken';
  } on Object {
    return null;
  } finally {
    client.close(force: true);
  }
}
