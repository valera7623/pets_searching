import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/api_photo_storage.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/features/announcements/data/remote/firestore_announcement_remote_data_source.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

/// Пишет объявления на сервер и сразу кладёт их в локальный кэш.
/// Лента и карта читают кэш, поэтому без сети остаются последние данные.
class CachingAnnouncementRepository implements AnnouncementRepository {
  CachingAnnouncementRepository({
    required this.local,
    required this.remote,
    this.photos = const ApiPhotoStorage(),
  });

  final AnnouncementRepository local;
  final AnnouncementRemoteDataSource remote;
  final ApiPhotoStorage photos;
  StreamSubscription<List<Announcement>>? _remoteSub;
  bool _listening = false;
  Set<String>? _lastRemoteIds;

  void _ensureRemote() {
    if (_listening || !AppBackend.isReady) return;
    _listening = true;
    _remoteSub = remote.watchAll().listen(
      (remoteItems) async {
        final remoteIds = {for (final item in remoteItems) item.id};
        for (final item in remoteItems) {
          await local.save(item);
        }
        final cached = await local.watchAll().first;
        for (final item in cached) {
          final goneFromServer =
              _lastRemoteIds != null &&
              _lastRemoteIds!.contains(item.id) &&
              !remoteIds.contains(item.id);
          if (goneFromServer ||
              (item.id.startsWith('seed-') && !remoteIds.contains(item.id))) {
            await local.delete(item.id);
          }
        }
        _lastRemoteIds = remoteIds;
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint(
          'Firestore недоступен, показан локальный кэш: $error\n$stackTrace',
        );
      },
    );
  }

  @override
  Stream<List<Announcement>> watchAll() {
    _ensureRemote();
    return local.watchAll();
  }

  @override
  Future<Announcement?> findById(String id) => local.findById(id);

  @override
  Future<void> save(Announcement announcement) async {
    final next = await _withUploadedPhotos(announcement);
    await local.save(next);
    if (!AppBackend.isReady) return;
    try {
      await remote.publish(next);
    } on Object catch (error, stackTrace) {
      debugPrint(
        'Объявление осталось в кэше, сервер недоступен: $error\n$stackTrace',
      );
    }
  }

  @override
  Future<void> updateStatus(String id, AnnouncementStatus status) async {
    final current = await local.findById(id);
    if (current == null) return;
    final next = current.copyWith(status: status);
    await local.save(next);
    if (!AppBackend.isReady) return;
    try {
      await remote.publish(next);
    } on Object catch (error, stackTrace) {
      debugPrint('Статус сохранён локально: $error\n$stackTrace');
    }
  }

  @override
  Future<void> delete(String id) async {
    if (AppBackend.isReady) {
      try {
        await remote.delete(id);
      } on Object catch (error, stackTrace) {
        debugPrint('Удаление на сервере не удалось: $error\n$stackTrace');
        rethrow;
      }
    }
    await local.delete(id);
  }

  Future<Announcement> _withUploadedPhotos(Announcement announcement) async {
    if (!AppBackend.isReady || announcement.photoUrls.isEmpty) {
      return announcement;
    }
    try {
      final urls = <String>[];
      for (var i = 0; i < announcement.photoUrls.length; i++) {
        final source = announcement.photoUrls[i];
        urls.add(
          await photos.upload(
            path:
                'announcements/${announcement.authorId}/${announcement.id}/$i.jpg',
            source: source,
          ),
        );
      }
      return announcement.copyWith(photoUrls: urls);
    } on Object catch (error, stackTrace) {
      debugPrint(
        'Фото не загрузились, объявление сохранится как есть: $error\n$stackTrace',
      );
      return announcement;
    }
  }

  @override
  Future<void> dispose() async {
    await _remoteSub?.cancel();
    await local.dispose();
  }
}
