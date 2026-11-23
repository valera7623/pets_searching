import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

enum AnnouncementType { lost, found }

enum AnnouncementStatus { active, resolved }

extension AnnouncementTypeLabel on AnnouncementType {
  String get title => switch (this) {
    AnnouncementType.lost => 'Потеряно',
    AnnouncementType.found => 'Найдено',
  };

  String get actionTitle => switch (this) {
    AnnouncementType.lost => 'Потерялось',
    AnnouncementType.found => 'Нашлось',
  };
}

extension AnnouncementStatusLabel on AnnouncementStatus {
  String get title => switch (this) {
    AnnouncementStatus.active => 'Активно',
    AnnouncementStatus.resolved => 'Нашлось',
  };
}

class Announcement {
  const Announcement({
    required this.id,
    required this.type,
    required this.status,
    required this.animal,
    required this.description,
    required this.location,
    required this.contactPhone,
    required this.authorId,
    required this.authorName,
    required this.photoUrls,
    required this.createdAt,
  });

  final String id;
  final AnnouncementType type;
  final AnnouncementStatus status;
  final AnimalDetails animal;
  final String description;
  final GeoPoint location;
  final String contactPhone;
  final String authorId;
  final String authorName;
  final List<String> photoUrls;
  final DateTime createdAt;

  String get title => '${type.actionTitle}: ${animal.headline}';

  Announcement copyWith({
    String? id,
    AnnouncementType? type,
    AnnouncementStatus? status,
    AnimalDetails? animal,
    String? description,
    GeoPoint? location,
    String? contactPhone,
    String? authorId,
    String? authorName,
    List<String>? photoUrls,
    DateTime? createdAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      animal: animal ?? this.animal,
      description: description ?? this.description,
      location: location ?? this.location,
      contactPhone: contactPhone ?? this.contactPhone,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      photoUrls: photoUrls ?? this.photoUrls,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

List<Announcement> applyTypeFilter(
  List<Announcement> items,
  AnnouncementType? type,
) {
  if (type == null) return items;
  return [
    for (final item in items)
      if (item.type == type) item,
  ];
}
