import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/features/announcements/data/remote/firestore_announcement_remote_data_source.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

class HttpAnnouncementRemoteDataSource implements AnnouncementRemoteDataSource {
  const HttpAnnouncementRemoteDataSource({this.client = const ApiClient()});

  final ApiClient client;

  @override
  Stream<List<Announcement>> watchAll() {
    if (!AppBackend.isReady) return const Stream.empty();
    late StreamController<List<Announcement>> controller;
    Timer? timer;
    var closed = false;

    Future<void> tick() async {
      try {
        final items = await fetchAll();
        if (!closed) controller.add(items);
      } on Object catch (error, stackTrace) {
        debugPrint('Объявления с сервера не получены: $error\n$stackTrace');
      }
    }

    controller = StreamController<List<Announcement>>(
      onListen: () {
        tick();
        timer = Timer.periodic(const Duration(seconds: 8), (_) => tick());
      },
      onCancel: () {
        closed = true;
        timer?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<List<Announcement>> fetchAll() async {
    if (!AppBackend.isReady) return const [];
    final decoded = await client.send('GET', '/announcements');
    if (decoded is! List) return const [];
    return [
      for (final item in decoded)
        if (item is Map) ?_tryParse(Map<String, dynamic>.from(item)),
    ];
  }

  @override
  Future<void> publish(Announcement announcement) async {
    if (!AppBackend.isReady) {
      throw UnsupportedError(
        'Сервер недоступен. Объявление сохранено на устройстве.',
      );
    }
    await client.send(
      'PUT',
      '/announcements/${announcement.id}',
      body: _toMap(announcement),
    );
  }

  @override
  Future<void> updateStatus(String id, AnnouncementStatus status) async {
    if (!AppBackend.isReady) {
      throw UnsupportedError('Сервер недоступен.');
    }
    await client.send(
      'PATCH',
      '/announcements/$id/status',
      body: {'status': status.name},
    );
  }

  @override
  Future<void> delete(String id) async {
    if (!AppBackend.isReady) {
      throw UnsupportedError('Сервер недоступен.');
    }
    await client.send('DELETE', '/announcements/$id');
  }

  Announcement? _tryParse(Map<String, dynamic> data) {
    try {
      return _fromMap(data);
    } on Object catch (error) {
      debugPrint('Пропущено объявление ${data['id']}: $error');
      return null;
    }
  }

  Map<String, dynamic> _toMap(Announcement announcement) {
    return {
      'id': announcement.id,
      'type': announcement.type.name,
      'status': announcement.status.name,
      'species': announcement.animal.species.name,
      'breed': announcement.animal.breed,
      'color': announcement.animal.color,
      'features': announcement.animal.features,
      'description': announcement.description,
      'latitude': announcement.location.latitude,
      'longitude': announcement.location.longitude,
      'district': announcement.location.district,
      'address': announcement.location.address,
      'contactPhone': announcement.contactPhone,
      'authorId': announcement.authorId,
      'authorName': announcement.authorName,
      'photoUrls': announcement.photoUrls,
      'createdAt': announcement.createdAt.toUtc().toIso8601String(),
    };
  }

  Announcement _fromMap(Map<String, dynamic> data) {
    return Announcement(
      id: data['id'] as String,
      type: AnnouncementType.values.byName(data['type'] as String),
      status: AnnouncementStatus.values.byName(
        data['status'] as String? ?? AnnouncementStatus.active.name,
      ),
      animal: AnimalDetails(
        species: AnimalSpecies.values.byName(data['species'] as String),
        breed: data['breed'] as String?,
        color: data['color'] as String? ?? '',
        features: data['features'] as String?,
      ),
      description: data['description'] as String? ?? '',
      location: GeoPoint(
        latitude: (data['latitude'] as num).toDouble(),
        longitude: (data['longitude'] as num).toDouble(),
        district: data['district'] as String?,
        address: data['address'] as String?,
      ),
      contactPhone: data['contactPhone'] as String? ?? '',
      authorId: data['authorId'] as String? ?? '',
      authorName: data['authorName'] as String? ?? '',
      photoUrls: [
        for (final url in (data['photoUrls'] as List<dynamic>? ?? const []))
          url.toString(),
      ],
      createdAt: DateTime.parse(data['createdAt'] as String).toUtc(),
    );
  }
}
