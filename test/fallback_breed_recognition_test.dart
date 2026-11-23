import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:searching_for_pets/features/announcements/data/breed/fallback_breed_recognition_service.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/services/breed_recognition_service.dart';

class _StubBreedService extends BreedRecognitionService {
  _StubBreedService({this.result, this.error});

  BreedSuggestion? result;
  String? error;

  @override
  String? get lastError => error;

  @override
  Future<BreedSuggestion?> recognize(Uint8List imageBytes) async => result;
}

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);

  test('локальный результат предпочтительнее серверного', () async {
    final service = FallbackBreedRecognitionService(
      local: _StubBreedService(
        result: const BreedSuggestion(
          breed: 'Лабрадор',
          confidence: 0.9,
          species: AnimalSpecies.dog,
        ),
      ),
      remote: _StubBreedService(
        result: const BreedSuggestion(
          breed: 'Мопс',
          confidence: 0.8,
          species: AnimalSpecies.dog,
        ),
      ),
    );
    final suggestion = await service.recognize(bytes);
    expect(suggestion?.breed, 'Лабрадор');
  });

  test('сервер вызывается, если локально пусто', () async {
    final service = FallbackBreedRecognitionService(
      local: _StubBreedService(error: 'model missing'),
      remote: _StubBreedService(
        result: const BreedSuggestion(
          breed: 'Сибирский хаски',
          confidence: 0.7,
          species: AnimalSpecies.dog,
        ),
      ),
    );
    final suggestion = await service.recognize(bytes);
    expect(suggestion?.breed, 'Сибирский хаски');
    expect(service.lastError, isNull);
  });
}
