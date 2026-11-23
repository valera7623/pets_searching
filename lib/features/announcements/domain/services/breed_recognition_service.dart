import 'dart:typed_data';

import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';

class BreedSuggestion {
  const BreedSuggestion({
    required this.breed,
    required this.confidence,
    this.species,
  });

  final String breed;
  final double confidence;
  final AnimalSpecies? species;
}

/// Распознавание породы по фото. Ошибка или пустой ответ не мешают
/// создать объявление: породу можно ввести вручную.
abstract class BreedRecognitionService {
  const BreedRecognitionService();

  /// Текст последней ошибки загрузки или инференса, если есть.
  String? get lastError => null;

  Future<BreedSuggestion?> recognize(Uint8List imageBytes);
}

class UnavailableBreedRecognitionService extends BreedRecognitionService {
  const UnavailableBreedRecognitionService();

  @override
  Future<BreedSuggestion?> recognize(Uint8List imageBytes) async => null;
}
