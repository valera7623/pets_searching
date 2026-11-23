import 'package:flutter_test/flutter_test.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/domain/geo_distance.dart';

void main() {
  final origin = const GeoPoint(latitude: 55.75, longitude: 37.62);
  final near = _item('near', 55.755, 37.62, DateTime.utc(2026, 11, 1));
  final far = _item('far', 55.90, 37.62, DateTime.utc(2026, 11, 20));
  final resolved = _item(
    'done',
    55.751,
    37.62,
    DateTime.utc(2026, 11, 22),
    status: AnnouncementStatus.resolved,
  );

  test('около 0,01° широты — чуть больше километра', () {
    final km = distanceKm(
      origin,
      const GeoPoint(latitude: 55.76, longitude: 37.62),
    );
    expect(km, inInclusiveRange(1.0, 1.2));
    expect(formatDistanceKm(1.24), '1,2 км');
    expect(formatDistanceKm(0.85), '850 м');
  });

  test('без геолокации радиус не отсекает объявления', () {
    final ranked = rankFeed(
      [near, far],
      const FeedQuery(radius: SearchRadius.km1),
      null,
      now: DateTime.utc(2026, 11, 23),
    );
    expect(ranked.map((item) => item.announcement.id), ['far', 'near']);
  });

  test('радиус 1 км оставляет только близкие и сортирует по расстоянию', () {
    final ranked = rankFeed(
      [far, near],
      const FeedQuery(radius: SearchRadius.km1, sort: FeedSort.distance),
      origin,
      now: DateTime.utc(2026, 11, 23),
    );
    expect(ranked.map((item) => item.announcement.id), ['near']);
    expect(ranked.single.distanceKm, lessThan(1));
  });

  test('статус и дата сужают список', () {
    final now = DateTime.utc(2026, 11, 23, 12);
    final active = rankFeed(
      [near, resolved],
      const FeedQuery(status: StatusFilter.active, radius: SearchRadius.city),
      origin,
      now: now,
    );
    expect(active.map((item) => item.announcement.id), ['near']);

    final today = rankFeed(
      [near, far],
      const FeedQuery(date: DateFilter.today, radius: SearchRadius.city),
      null,
      now: now,
    );
    expect(today, isEmpty);
  });
}

Announcement _item(
  String id,
  double latitude,
  double longitude,
  DateTime createdAt, {
  AnnouncementStatus status = AnnouncementStatus.active,
}) {
  return Announcement(
    id: id,
    type: AnnouncementType.lost,
    status: status,
    animal: const AnimalDetails(species: AnimalSpecies.dog, color: 'рыжий'),
    description: 'описание объявления',
    location: GeoPoint(latitude: latitude, longitude: longitude),
    contactPhone: '+7 900 000-00-00',
    authorId: 'user',
    authorName: 'Автор',
    photoUrls: const [],
    createdAt: createdAt,
  );
}
