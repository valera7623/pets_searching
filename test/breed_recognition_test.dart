import 'package:flutter_test/flutter_test.dart';
import 'package:searching_for_pets/features/announcements/data/breed/breed_suggestion_picker.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';

void main() {
  test('уверенный лабрадор становится подсказкой', () {
    final suggestion = suggestBreed([
      const ScoredLabel('Labrador retriever', 0.87),
      const ScoredLabel('golden retriever', 0.05),
    ]);
    expect(suggestion?.breed, 'Лабрадор');
    expect(suggestion?.species, AnimalSpecies.dog);
    expect(suggestion?.confidence, 0.87);
  });

  test('не собака и слабая уверенность не подставляют породу', () {
    expect(
      suggestBreed([const ScoredLabel('tabby', 0.05)]),
      isNull,
    );
    expect(
      suggestBreed([const ScoredLabel('sports car', 0.9)]),
      isNull,
    );
  });

  test('порода берётся не только с первого места рейтинга', () {
    final suggestion = suggestBreed([
      const ScoredLabel('sports car', 0.4),
      const ScoredLabel('Labrador retriever', 0.25),
    ]);
    expect(suggestion?.breed, 'Лабрадор');
  });
}
