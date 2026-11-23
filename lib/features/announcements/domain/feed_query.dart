import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/announcements/domain/geo_distance.dart';

const _unset = Object();

enum SearchRadius {
  km1(1, '1 км'),
  km3(3, '3 км'),
  km5(5, '5 км'),
  km10(10, '10 км'),
  km25(25, '25 км'),
  city(null, 'Весь город');

  const SearchRadius(this.km, this.label);

  final double? km;
  final String label;
}

enum FeedSort {
  date('По дате'),
  distance('По расстоянию');

  const FeedSort(this.label);

  final String label;
}

enum StatusFilter {
  active('Активные'),
  resolved('Нашлись'),
  all('Все');

  const StatusFilter(this.label);

  final String label;
}

enum DateFilter {
  today('За сегодня'),
  threeDays('За 3 дня'),
  week('За неделю'),
  month('За месяц'),
  all('Все');

  const DateFilter(this.label);

  final String label;

  Duration? get window => switch (this) {
    DateFilter.today => null,
    DateFilter.threeDays => const Duration(days: 3),
    DateFilter.week => const Duration(days: 7),
    DateFilter.month => const Duration(days: 30),
    DateFilter.all => null,
  };
}

class FeedQuery {
  const FeedQuery({
    this.type,
    this.species,
    this.text = '',
    this.status = StatusFilter.all,
    this.date = DateFilter.all,
    this.radius = SearchRadius.km10,
    this.sort = FeedSort.date,
  });

  final AnnouncementType? type;
  final AnimalSpecies? species;
  final String text;
  final StatusFilter status;
  final DateFilter date;
  final SearchRadius radius;
  final FeedSort sort;

  bool get hasActiveFilters =>
      type != null ||
      species != null ||
      text.trim().isNotEmpty ||
      status != StatusFilter.all ||
      date != DateFilter.all ||
      radius != SearchRadius.km10 ||
      sort != FeedSort.date;

  FeedQuery copyWith({
    Object? type = _unset,
    Object? species = _unset,
    String? text,
    StatusFilter? status,
    DateFilter? date,
    SearchRadius? radius,
    FeedSort? sort,
  }) {
    return FeedQuery(
      type: identical(type, _unset) ? this.type : type as AnnouncementType?,
      species: identical(species, _unset)
          ? this.species
          : species as AnimalSpecies?,
      text: text ?? this.text,
      status: status ?? this.status,
      date: date ?? this.date,
      radius: radius ?? this.radius,
      sort: sort ?? this.sort,
    );
  }
}

class FeedEntry {
  const FeedEntry({required this.announcement, this.distanceKm});

  final Announcement announcement;
  final double? distanceKm;
}

/// Фильтр без радиуса и без перестановки: так устроены прежние проверки ленты.
List<Announcement> applyFeedQuery(List<Announcement> items, FeedQuery query) {
  final needle = _normalize(query.text);
  final cutoff = _cutoff(query.date, DateTime.now());
  return [
    for (final item in items)
      if (_matches(item, query, needle, cutoff)) item,
  ];
}

/// Фильтр, радиус и сортировка за один проход по списку.
List<FeedEntry> rankFeed(
  List<Announcement> items,
  FeedQuery query,
  GeoPoint? origin, {
  DateTime? now,
}) {
  final needle = _normalize(query.text);
  final cutoff = _cutoff(query.date, now ?? DateTime.now());
  final limit = origin == null ? null : query.radius.km;
  final ranked = <FeedEntry>[];
  for (final item in items) {
    if (!_matches(item, query, needle, cutoff)) continue;
    double? km;
    if (origin != null) {
      km = distanceKm(origin, item.location);
      if (limit != null && km > limit) continue;
    }
    ranked.add(FeedEntry(announcement: item, distanceKm: km));
  }
  if (query.sort == FeedSort.distance && origin != null) {
    ranked.sort(
      (a, b) => (a.distanceKm ?? double.infinity).compareTo(
        b.distanceKm ?? double.infinity,
      ),
    );
  } else {
    ranked.sort(
      (a, b) => b.announcement.createdAt.compareTo(a.announcement.createdAt),
    );
  }
  return ranked;
}

bool _matches(
  Announcement item,
  FeedQuery query,
  String needle,
  DateTime? cutoff,
) {
  if (query.type != null && item.type != query.type) return false;
  if (query.species != null && item.animal.species != query.species) {
    return false;
  }
  if (query.status == StatusFilter.active &&
      item.status != AnnouncementStatus.active) {
    return false;
  }
  if (query.status == StatusFilter.resolved &&
      item.status != AnnouncementStatus.resolved) {
    return false;
  }
  if (cutoff != null && item.createdAt.toLocal().isBefore(cutoff)) return false;
  if (needle.isEmpty) return true;
  final haystack = _normalize(
    [
      item.title,
      item.description,
      item.location.districtLabel,
      item.location.address,
      item.animal.color,
      item.animal.breed,
      item.animal.features,
      item.animal.species.title,
      item.authorName,
      item.type.title,
    ].whereType<String>().join(' '),
  );
  return haystack.contains(needle);
}

DateTime? _cutoff(DateFilter filter, DateTime now) {
  final local = now.toLocal();
  if (filter == DateFilter.today) {
    return DateTime(local.year, local.month, local.day);
  }
  final window = filter.window;
  if (window == null) return null;
  return local.subtract(window);
}

String _normalize(String value) {
  return value.toLowerCase().replaceAll('ё', 'е').trim();
}
