import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as im;
import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/api_exception.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/services/breed_recognition_service.dart';

/// Серверный fallback через Yandex vision (как у ИИ-садовника).
class HttpBreedRecognitionService extends BreedRecognitionService {
  HttpBreedRecognitionService({this.client = const ApiClient()});

  final ApiClient client;

  @override
  String? lastError;

  @override
  Future<BreedSuggestion?> recognize(Uint8List imageBytes) async {
    lastError = null;
    if (!AppBackend.isReady || ApiSession.token == null) {
      return null;
    }
    try {
      final prepared = _prepareJpeg(imageBytes);
      final decoded = await client.recognizeBreed(
        imageBase64: base64Encode(prepared),
        mimeType: 'image/jpeg',
      );
      final breed = decoded['breed'];
      final confidenceRaw = decoded['confidence'];
      final speciesRaw = decoded['species'];
      if (breed is! String || breed.trim().isEmpty) {
        return null;
      }
      final confidence = confidenceRaw is num
          ? confidenceRaw.toDouble().clamp(0.0, 1.0)
          : 0.0;
      if (confidence < 0.12) {
        return null;
      }
      AnimalSpecies? species;
      if (speciesRaw == 'dog') {
        species = AnimalSpecies.dog;
      } else if (speciesRaw == 'cat') {
        species = AnimalSpecies.cat;
      }
      return BreedSuggestion(
        breed: breed.trim(),
        confidence: confidence,
        species: species,
      );
    } on ApiException catch (error) {
      lastError = error.message;
      debugPrint('[Порода] сервер: ${error.message}');
      return null;
    } on Object catch (error, stackTrace) {
      lastError = error.toString();
      debugPrint('[Порода] сервер: $error\n$stackTrace');
      return null;
    }
  }

  /// Сжимаем как в ИИ-садовнике: длинная сторона ≤ 1600, JPEG ~80.
  Uint8List _prepareJpeg(Uint8List bytes) {
    final decoded = im.decodeImage(bytes);
    if (decoded == null) return bytes;
    var image = decoded;
    final longest = image.width > image.height ? image.width : image.height;
    if (longest > 1600) {
      final scale = 1600 / longest;
      image = im.copyResize(
        image,
        width: (image.width * scale).round().clamp(1, 1600),
        height: (image.height * scale).round().clamp(1, 1600),
        interpolation: im.Interpolation.linear,
      );
    }
    final encoded = im.encodeJpg(image, quality: 80);
    return Uint8List.fromList(encoded);
  }
}
