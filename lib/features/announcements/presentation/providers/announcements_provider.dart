import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  throw StateError('AnnouncementRepository должен быть переопределён в main');
});

final announcementsProvider = StreamProvider<List<Announcement>>((ref) {
  return ref.watch(announcementRepositoryProvider).watchAll();
});

final announcementByIdProvider = Provider.family<Announcement?, String>((
  ref,
  id,
) {
  final items = ref.watch(announcementsProvider).asData?.value;
  if (items == null) return null;
  for (final item in items) {
    if (item.id == id) return item;
  }
  return null;
});
