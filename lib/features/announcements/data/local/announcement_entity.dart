import 'package:isar_community/isar.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

part 'announcement_entity.g.dart';

@collection
class AnnouncementEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String announcementId;

  late String typeName;
  late String statusName;
  late String speciesName;
  String? breed;
  late String color;
  String? features;
  late String description;
  late double latitude;
  late double longitude;
  String? district;
  String? address;
  late String contactPhone;
  late String authorId;
  late String authorName;
  List<String> photoUrls = [];
  late DateTime createdAt;

  static AnnouncementEntity fromDomain(Announcement announcement) {
    return AnnouncementEntity()
      ..announcementId = announcement.id
      ..typeName = announcement.type.name
      ..statusName = announcement.status.name
      ..speciesName = announcement.animal.species.name
      ..breed = announcement.animal.breed
      ..color = announcement.animal.color
      ..features = announcement.animal.features
      ..description = announcement.description
      ..latitude = announcement.location.latitude
      ..longitude = announcement.location.longitude
      ..district = announcement.location.district
      ..address = announcement.location.address
      ..contactPhone = announcement.contactPhone
      ..authorId = announcement.authorId
      ..authorName = announcement.authorName
      ..photoUrls = announcement.photoUrls
      ..createdAt = announcement.createdAt;
  }

  Announcement toDomain() {
    return Announcement(
      id: announcementId,
      type: AnnouncementType.values.byName(typeName),
      status: AnnouncementStatus.values.byName(statusName),
      animal: AnimalDetails(
        species: AnimalSpecies.values.byName(speciesName),
        breed: breed,
        color: color,
        features: features,
      ),
      description: description,
      location: GeoPoint(
        latitude: latitude,
        longitude: longitude,
        district: district,
        address: address,
      ),
      contactPhone: contactPhone,
      authorId: authorId,
      authorName: authorName,
      photoUrls: photoUrls,
      createdAt: createdAt,
    );
  }
}
