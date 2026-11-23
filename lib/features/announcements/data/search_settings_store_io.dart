import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';

Future<File> _file() async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/pet_search_filters.json');
}

Future<FeedQuery?> readSearchSettings() async {
  try {
    final file = await _file();
    if (!await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map) return null;
    return FeedQuery(
      type: _enum(AnnouncementType.values, decoded['type']),
      species: _enum(AnimalSpecies.values, decoded['species']),
      status: _enum(StatusFilter.values, decoded['status']) ?? StatusFilter.all,
      date: _enum(DateFilter.values, decoded['date']) ?? DateFilter.all,
      radius:
          _enum(SearchRadius.values, decoded['radius']) ?? SearchRadius.km10,
      sort: _enum(FeedSort.values, decoded['sort']) ?? FeedSort.date,
    );
  } on Object {
    return null;
  }
}

Future<void> writeSearchSettings(FeedQuery query) async {
  try {
    final file = await _file();
    await file.writeAsString(
      jsonEncode({
        'type': query.type?.name,
        'species': query.species?.name,
        'status': query.status.name,
        'date': query.date.name,
        'radius': query.radius.name,
        'sort': query.sort.name,
      }),
    );
  } on Object {
    // Настройки останутся на текущий сеанс.
  }
}

T? _enum<T extends Enum>(List<T> values, Object? name) {
  if (name is! String || name.isEmpty) return null;
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}
