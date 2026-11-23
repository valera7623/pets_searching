import 'package:searching_for_pets/features/announcements/data/local/announcement_repository_factory_memory.dart'
    if (dart.library.io) 'package:searching_for_pets/features/announcements/data/local/announcement_repository_factory_io.dart'
    as repository_factory;
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

Future<AnnouncementRepository> openAnnouncementRepository({
  bool seedIfEmpty = true,
}) {
  return repository_factory.openAnnouncementRepository(
    seedIfEmpty: seedIfEmpty,
  );
}
