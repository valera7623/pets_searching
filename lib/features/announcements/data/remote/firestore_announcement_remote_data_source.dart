import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint;
import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/firebase_bootstrap.dart';
import 'package:searching_for_pets/core/backend/firebase_collections.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

abstract class AnnouncementRemoteDataSource {
  Stream<List<Announcement>> watchAll();

  Future<List<Announcement>> fetchAll();

  Future<void> publish(Announcement announcement);

  Future<void> updateStatus(String id, AnnouncementStatus status);

  Future<void> delete(String id);
}

class FirestoreAnnouncementRemoteDataSource
    implements AnnouncementRemoteDataSource {
  const FirestoreAnnouncementRemoteDataSource();

  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection(FirebaseCollections.announcements);

  @override
  Stream<List<Announcement>> watchAll() {
    if (!FirebaseBootstrap.isReady) return const Stream.empty();
    return _collection.snapshots().map((snapshot) {
      return [for (final doc in snapshot.docs) ?_tryParse(doc.id, doc.data())];
    });
  }

  @override
  Future<List<Announcement>> fetchAll() async {
    if (!FirebaseBootstrap.isReady) return const [];
    final snapshot = await _collection.get();
    return [for (final doc in snapshot.docs) ?_tryParse(doc.id, doc.data())];
  }

  @override
  Future<void> publish(Announcement announcement) async {
    if (!FirebaseBootstrap.isReady) {
      throw UnsupportedError(
        'Cloud Firestore не подключён. Объявление сохраняется только локально.',
      );
    }
    await _collection.doc(announcement.id).set(_toMap(announcement));
  }

  @override
  Future<void> updateStatus(String id, AnnouncementStatus status) async {
    if (!FirebaseBootstrap.isReady) {
      throw UnsupportedError('Cloud Firestore не подключён.');
    }
    await _collection.doc(id).set({
      'status': status.name,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> delete(String id) async {
    if (!FirebaseBootstrap.isReady) {
      throw UnsupportedError('Cloud Firestore не подключён.');
    }
    await _collection.doc(id).delete();
  }

  Announcement? _tryParse(String id, Map<String, dynamic> data) {
    try {
      return _fromMap(id, data);
    } on Object catch (error) {
      debugPrint('Пропущено объявление $id: $error');
      return null;
    }
  }

  Map<String, dynamic> _toMap(Announcement announcement) {
    return {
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
      'createdAt': Timestamp.fromDate(announcement.createdAt.toUtc()),
    };
  }

  Announcement _fromMap(String id, Map<String, dynamic> data) {
    return Announcement(
      id: id,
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
      createdAt: _date(data['createdAt']),
    );
  }

  DateTime _date(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.parse(value).toUtc();
    return DateTime.now().toUtc();
  }
}
