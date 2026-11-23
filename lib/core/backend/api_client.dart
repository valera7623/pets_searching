import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:searching_for_pets/core/backend/api_exception.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';

class ApiSession {
  static String? token;
  static final http.Client client = http.Client();
}

class ApiClient {
  const ApiClient();

  Future<bool> ping() async {
    try {
      final response = await ApiSession.client
          .get(Uri.parse('${AppBackend.baseUrl}/health'))
          .timeout(const Duration(seconds: 8));
      return response.statusCode == 200;
    } on Object {
      return false;
    }
  }

  Future<dynamic> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final request = http.Request(method, Uri.parse('${AppBackend.baseUrl}$path'));
    request.headers['accept'] = 'application/json';
    if (auth && ApiSession.token != null) {
      request.headers['authorization'] = 'Bearer ${ApiSession.token}';
    }
    if (body != null) {
      request.headers['content-type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await ApiSession.client.send(request).timeout(timeout),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> uploadBytes(List<int> bytes) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppBackend.baseUrl}/uploads'),
    );
    if (ApiSession.token != null) {
      request.headers['authorization'] = 'Bearer ${ApiSession.token}';
    }
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: 'photo.jpg'),
    );
    final response = await http.Response.fromStream(
      await ApiSession.client.send(request).timeout(const Duration(seconds: 40)),
    );
    final decoded = _decode(response);
    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiException('Сервер не принял фото');
  }

  /// Серверный fallback породы (Yandex vision, как у ИИ-садовника).
  Future<Map<String, dynamic>> recognizeBreed({
    required String imageBase64,
    String mimeType = 'image/jpeg',
  }) async {
    final decoded = await send(
      'POST',
      '/recognize-breed',
      body: {
        'imageBase64': imageBase64,
        'mimeType': mimeType,
      },
      timeout: const Duration(seconds: 50),
    );
    if (decoded is Map<String, dynamic>) return decoded;
    throw ApiException('Сервер не вернул породу');
  }

  dynamic _decode(http.Response response) {
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = response.body;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    final detail = decoded is Map ? decoded['detail'] : null;
    throw ApiException(
      detail is String ? detail : 'Сервер ответил ошибкой ${response.statusCode}',
    );
  }
}
