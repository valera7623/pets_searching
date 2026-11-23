import 'dart:typed_data';

import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';

class AnnouncementDraft {
  const AnnouncementDraft({
    required this.type,
    required this.species,
    required this.breed,
    required this.color,
    required this.features,
    required this.description,
    required this.phone,
    required this.district,
    required this.location,
    required this.photoUrls,
  });

  final AnnouncementType type;
  final AnimalSpecies species;
  final String breed;
  final String color;
  final String features;
  final String description;
  final String phone;
  final String district;
  final GeoPoint? location;
  final List<String> photoUrls;

  String? validate() {
    if (photoUrls.isEmpty) return 'Добавьте хотя бы одно фото';
    if (photoUrls.length > 5) return 'Можно приложить не больше 5 фото';
    if (color.trim().isEmpty) return 'Укажите окрас';
    if (description.trim().length < 10) {
      return 'Опишите ситуацию хотя бы в паре предложений';
    }
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 11) {
      return 'Укажите телефон в формате +7 или 8 и 10 цифр';
    }
    if (location == null) {
      return 'Отметьте место на карте или отправьте геолокацию';
    }
    if (district.trim().isEmpty) return 'Укажите район';
    return null;
  }

  Announcement toAnnouncement({
    required String id,
    required UserProfile author,
    DateTime? createdAt,
  }) {
    final point = location!;
    return Announcement(
      id: id,
      type: type,
      status: AnnouncementStatus.active,
      animal: AnimalDetails(
        species: species,
        breed: breed.trim().isEmpty ? null : breed.trim(),
        color: color.trim(),
        features: features.trim().isEmpty ? null : features.trim(),
      ),
      description: description.trim(),
      location: point.copyWith(district: district.trim()),
      contactPhone: phone.trim(),
      authorId: author.id,
      authorName: author.name,
      photoUrls: photoUrls,
      createdAt: createdAt ?? DateTime.now().toUtc(),
    );
  }
}

typedef DraftPhotoBytes = Uint8List;
