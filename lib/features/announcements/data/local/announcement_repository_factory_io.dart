import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/features/announcements/data/local/isar_announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/data/local/memory_announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

Future<AnnouncementRepository> openAnnouncementRepository({
  bool seedIfEmpty = true,
}) async {
  try {
    return await IsarAnnouncementRepository.open(seedIfEmpty: seedIfEmpty);
  } on Object catch (error, stackTrace) {
    debugPrint(
      'Isar недоступен, лента останется в памяти: $error\n$stackTrace',
    );
    return MemoryAnnouncementRepository(seedIfEmpty ? null : const []);
  }
}
