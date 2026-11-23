import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/feed_providers.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/user_location_provider.dart';

class SelectedAnnouncementController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectedAnnouncementIdProvider =
    NotifierProvider<SelectedAnnouncementController, String?>(
      SelectedAnnouncementController.new,
    );

/// Карта использует те же фильтры и радиус, что и лента.
final filteredAnnouncementsProvider = Provider<AsyncValue<List<Announcement>>>((
  ref,
) {
  final query = ref.watch(feedQueryProvider);
  final origin = ref.watch(userLocationProvider).value;
  return ref
      .watch(announcementsProvider)
      .whenData(
        (items) => [
          for (final entry in rankFeed(items, query, origin))
            entry.announcement,
        ],
      );
});

final selectedAnnouncementProvider = Provider<Announcement?>((ref) {
  final id = ref.watch(selectedAnnouncementIdProvider);
  final items = ref.watch(filteredAnnouncementsProvider).asData?.value;
  if (id == null || items == null) return null;
  for (final item in items) {
    if (item.id == id) return item;
  }
  return null;
});
