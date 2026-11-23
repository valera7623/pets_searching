import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/announcements/data/search_settings_store.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/user_location_provider.dart';

class FeedQueryController extends Notifier<FeedQuery> {
  var _touched = false;

  @override
  FeedQuery build() {
    Future.microtask(_restore);
    return const FeedQuery();
  }

  Future<void> _restore() async {
    final saved = await readSearchSettings();
    if (!ref.mounted || _touched || saved == null) return;
    state = saved.copyWith(text: state.text);
  }

  void setType(AnnouncementType? type) => _update(state.copyWith(type: type));

  void setSpecies(AnimalSpecies? species) =>
      _update(state.copyWith(species: species));

  void setText(String text) => _update(state.copyWith(text: text));

  void setStatus(StatusFilter status) =>
      _update(state.copyWith(status: status));

  void setDate(DateFilter date) => _update(state.copyWith(date: date));

  void setRadius(SearchRadius radius) =>
      _update(state.copyWith(radius: radius));

  void setSort(FeedSort sort) => _update(state.copyWith(sort: sort));

  void reset() => _update(const FeedQuery());

  void _update(FeedQuery next) {
    _touched = true;
    state = next;
    // Текст поиска не сохраняем между сессиями.
    writeSearchSettings(next.copyWith(text: ''));
  }
}

final feedQueryProvider = NotifierProvider<FeedQueryController, FeedQuery>(
  FeedQueryController.new,
);

final feedAnnouncementsProvider = Provider<AsyncValue<List<FeedEntry>>>((ref) {
  final query = ref.watch(feedQueryProvider);
  final origin = ref.watch(userLocationProvider).value;
  return ref
      .watch(announcementsProvider)
      .whenData((items) => rankFeed(items, query, origin));
});
