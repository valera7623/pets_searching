import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/features/announcements/domain/services/breed_recognition_service.dart';

/// Сначала локальный TFLite, при пустом ответе — серверный Yandex (ИИ-садовник).
class FallbackBreedRecognitionService extends BreedRecognitionService {
  FallbackBreedRecognitionService({required this.local, required this.remote});

  final BreedRecognitionService local;
  final BreedRecognitionService remote;

  @override
  String? lastError;

  @override
  Future<BreedSuggestion?> recognize(Uint8List imageBytes) async {
    lastError = null;
    final onDevice = await local.recognize(imageBytes);
    if (onDevice != null) {
      debugPrint(
        '[Порода] локально: ${onDevice.breed} '
        '${(onDevice.confidence * 100).round()}%',
      );
      return onDevice;
    }
    lastError = local.lastError;
    final onServer = await remote.recognize(imageBytes);
    if (onServer != null) {
      lastError = null;
      debugPrint(
        '[Порода] сервер: ${onServer.breed} '
        '${(onServer.confidence * 100).round()}%',
      );
      return onServer;
    }
    lastError = remote.lastError ?? lastError;
    return null;
  }
}
