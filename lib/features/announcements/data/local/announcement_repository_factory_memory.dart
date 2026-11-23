import 'package:searching_for_pets/features/announcements/data/local/memory_announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

Future<AnnouncementRepository> openAnnouncementRepository({
  bool seedIfEmpty = true,
}) async {
  return MemoryAnnouncementRepository(seedIfEmpty ? null : const []);
}
