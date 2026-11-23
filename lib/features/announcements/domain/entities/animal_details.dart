enum AnimalSpecies { dog, cat, bird, other }

extension AnimalSpeciesLabel on AnimalSpecies {
  String get title => switch (this) {
    AnimalSpecies.dog => 'Собака',
    AnimalSpecies.cat => 'Кошка',
    AnimalSpecies.bird => 'Птица',
    AnimalSpecies.other => 'Другое',
  };
}

class AnimalDetails {
  const AnimalDetails({
    required this.species,
    required this.color,
    this.breed,
    this.features,
  });

  final AnimalSpecies species;
  final String? breed;
  final String color;
  final String? features;

  String get headline {
    final breedName = breed?.trim();
    if (breedName != null && breedName.isNotEmpty) return breedName;
    return species.title;
  }
}
