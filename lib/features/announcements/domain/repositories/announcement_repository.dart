import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';

abstract class AnnouncementRepository {
  Stream<List<Announcement>> watchAll();

  Future<Announcement?> findById(String id);

  /// Сохраняет объявление в кэш и, если сервер доступен, отправляет его туда.
  Future<void> save(Announcement announcement);

  Future<void> updateStatus(String id, AnnouncementStatus status);

  Future<void> delete(String id);

  Future<void> dispose();
}
