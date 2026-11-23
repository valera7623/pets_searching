import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/domain/geo_distance.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/feed_providers.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/user_location_provider.dart';
import 'package:searching_for_pets/features/announcements/presentation/widgets/feed_announcement_card.dart';
import 'package:searching_for_pets/features/announcements/presentation/widgets/radius_selector.dart';
import 'package:searching_for_pets/features/announcements/presentation/widgets/search_filters_sheet.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/shared/widgets/swipe_to_delete.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(userLocationProvider.notifier).ensure(),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    _search.clear();
    ref.read(feedQueryProvider.notifier).reset();
  }

  Future<void> _deleteAnnouncement(Announcement item) async {
    await ref.read(announcementRepositoryProvider).delete(item.id);
  }

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    final query = ref.watch(feedQueryProvider);
    final feed = ref.watch(feedAnnouncementsProvider);
    final total = ref.watch(announcementsProvider).asData?.value.length;
    final userId = ref.watch(currentUserProvider)?.id;
    final hasLocation = ref.watch(userLocationProvider).value != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Лента',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _countLine(feed, total),
                    style: TextStyle(
                      color: AppColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('feed-search'),
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) =>
                        ref.read(feedQueryProvider.notifier).setText(value),
                    decoration: InputDecoration(
                      hintText: 'Порода, район, окрас',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Очистить поиск',
                              onPressed: () {
                                _search.clear();
                                ref
                                    .read(feedQueryProvider.notifier)
                                    .setText('');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<FeedSort>(
                          segments: [
                            for (final sort in FeedSort.values)
                              ButtonSegment(
                                value: sort,
                                label: Text(sort.label),
                              ),
                          ],
                          selected: {query.sort},
                          onSelectionChanged: (value) => ref
                              .read(feedQueryProvider.notifier)
                              .setSort(value.first),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Фильтры',
                        onPressed: () => showSearchFilters(context),
                        icon: Icon(
                          query.hasActiveFilters
                              ? Icons.filter_alt
                              : Icons.filter_alt_outlined,
                        ),
                      ),
                    ],
                  ),
                  if (query.sort == FeedSort.distance && !hasLocation) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Нет геолокации — список по дате, расстояние не считается.',
                      style: TextStyle(
                        color: AppColors.ink.withValues(alpha: 0.62),
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const RadiusSelector(),
                  if (!hasLocation)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Без геолокации радиус не применяется, показаны все объявления.',
                        style: TextStyle(
                          color: AppColors.ink.withValues(alpha: 0.62),
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: feed.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    Center(child: Text('Не удалось открыть ленту\n$error')),
                data: (items) {
                  if (items.isEmpty) {
                    final limited =
                        hasLocation && query.radius != SearchRadius.city;
                    return _EmptyFeed(
                      filtered: query.hasActiveFilters || limited,
                      onReset: _reset,
                      onShowAll: limited
                          ? () => ref
                                .read(feedQueryProvider.notifier)
                                .setRadius(SearchRadius.city)
                          : null,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final entry = items[index];
                      final item = entry.announcement;
                      final mine = userId != null && item.authorId == userId;
                      final distance =
                          query.sort == FeedSort.distance &&
                              entry.distanceKm != null
                          ? formatDistanceKm(entry.distanceKm!)
                          : null;
                      return SwipeToDelete(
                        itemKey: ValueKey('feed-${item.id}'),
                        enabled: mine,
                        confirmMessage:
                            'Объявление «${item.title}» будет удалено без возможности восстановления.',
                        onDelete: () => _deleteAnnouncement(item),
                        child: FeedAnnouncementCard(
                          announcement: item,
                          distanceLabel: distance,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _countLine(AsyncValue<List<FeedEntry>> feed, int? total) {
    final shown = feed.asData?.value.length;
    if (shown == null || total == null) return 'Загрузка объявлений';
    if (shown == total) return _announcementCount(total);
    return '${_announcementCount(shown)} из $total';
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({
    required this.filtered,
    required this.onReset,
    this.onShowAll,
  });

  final bool filtered;
  final VoidCallback onReset;
  final VoidCallback? onShowAll;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, color: AppColors.moss, size: 36),
            const SizedBox(height: 12),
            Text(
              filtered ? 'Ничего не нашлось' : 'Объявлений пока нет',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              filtered
                  ? 'Попробуйте другой запрос или снимите фильтр.'
                  : 'Создайте объявление, и оно появится здесь и на карте.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.ink.withValues(alpha: 0.65)),
            ),
            if (filtered) ...[
              const SizedBox(height: 16),
              if (onShowAll != null)
                FilledButton(
                  onPressed: onShowAll,
                  child: const Text('Весь город'),
                ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onReset,
                child: const Text('Сбросить фильтры'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _announcementCount(int count) {
  final mod10 = count % 10;
  final mod100 = count % 100;
  final word = (mod10 == 1 && mod100 != 11)
      ? 'объявление'
      : (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14))
      ? 'объявления'
      : 'объявлений';
  return '$count $word';
}
