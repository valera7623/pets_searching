import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/animal_details.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/feed_providers.dart';

Future<void> showSearchFilters(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const SearchFiltersSheet(),
  );
}

class SearchFiltersSheet extends ConsumerWidget {
  const SearchFiltersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppColors.bind(context);
    final query = ref.watch(feedQueryProvider);
    final controller = ref.read(feedQueryProvider.notifier);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Фильтры',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: controller.reset,
                  child: const Text('Сбросить'),
                ),
              ],
            ),
            _Section(
              title: 'Тип',
              children: [
                _Option(
                  label: 'Все',
                  selected: query.type == null,
                  onTap: () => controller.setType(null),
                ),
                _Option(
                  label: 'Потеряно',
                  selected: query.type == AnnouncementType.lost,
                  onTap: () => controller.setType(AnnouncementType.lost),
                ),
                _Option(
                  label: 'Найдено',
                  selected: query.type == AnnouncementType.found,
                  onTap: () => controller.setType(AnnouncementType.found),
                ),
              ],
            ),
            _Section(
              title: 'Вид',
              children: [
                _Option(
                  label: 'Любой',
                  selected: query.species == null,
                  onTap: () => controller.setSpecies(null),
                ),
                for (final species in AnimalSpecies.values)
                  _Option(
                    label: species.title,
                    selected: query.species == species,
                    onTap: () => controller.setSpecies(species),
                  ),
              ],
            ),
            _Section(
              title: 'Статус',
              children: [
                for (final status in StatusFilter.values)
                  _Option(
                    label: status.label,
                    selected: query.status == status,
                    onTap: () => controller.setStatus(status),
                  ),
              ],
            ),
            _Section(
              title: 'Дата',
              children: [
                for (final date in DateFilter.values)
                  _Option(
                    label: date.label,
                    selected: query.date == date,
                    onTap: () => controller.setDate(date),
                  ),
              ],
            ),
            _Section(
              title: 'Радиус',
              children: [
                for (final radius in SearchRadius.values)
                  _Option(
                    label: radius.label,
                    selected: query.radius == radius,
                    onTap: () => controller.setRadius(radius),
                  ),
              ],
            ),
            _Section(
              title: 'Сортировка ленты',
              children: [
                for (final sort in FeedSort.values)
                  _Option(
                    label: sort.label,
                    selected: query.sort == sort,
                    onTap: () => controller.setSort(sort),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.ink.withValues(alpha: 0.62),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.moss : AppColors.sand,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.onAccent : AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
