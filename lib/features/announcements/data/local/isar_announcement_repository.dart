import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:searching_for_pets/features/announcements/data/local/announcement_entity.dart';
import 'package:searching_for_pets/features/announcements/data/seed/sample_announcements.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

class IsarAnnouncementRepository implements AnnouncementRepository {
  IsarAnnouncementRepository(this._isar);

  final Isar _isar;

  static Future<IsarAnnouncementRepository> open({
    bool seedIfEmpty = true,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final isar = await Isar.open(
      [AnnouncementEntitySchema],
      directory: directory.path,
      name: 'pet_search',
    );
    final repository = IsarAnnouncementRepository(isar);
    final count = await isar.announcementEntitys.count();
    if (seedIfEmpty && count == 0) {
      await isar.writeTxn(() async {
        await isar.announcementEntitys.putAll([
          for (final announcement in sampleAnnouncements())
            AnnouncementEntity.fromDomain(announcement),
        ]);
      });
    }
    return repository;
  }

  @override
  Stream<List<Announcement>> watchAll() {
    return _isar.announcementEntitys.where().watch(fireImmediately: true).map((
      rows,
    ) {
      final items = [for (final row in rows) row.toDomain()];
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  @override
  Future<Announcement?> findById(String id) async {
    final row = await _isar.announcementEntitys
        .filter()
        .announcementIdEqualTo(id)
        .findFirst();
    return row?.toDomain();
  }

  @override
  Future<void> save(Announcement announcement) async {
    await _isar.writeTxn(() async {
      await _isar.announcementEntitys.put(
        AnnouncementEntity.fromDomain(announcement),
      );
    });
  }

  @override
  Future<void> updateStatus(String id, AnnouncementStatus status) async {
    final current = await findById(id);
    if (current == null) return;
    await save(current.copyWith(status: status));
  }

  @override
  Future<void> delete(String id) async {
    await _isar.writeTxn(() async {
      final row = await _isar.announcementEntitys
          .filter()
          .announcementIdEqualTo(id)
          .findFirst();
      if (row != null) {
        await _isar.announcementEntitys.delete(row.id);
      }
    });
  }

  @override
  Future<void> dispose() => _isar.close();
}
