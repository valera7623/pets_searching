import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/feed_query.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/feed_providers.dart';

class RadiusSelector extends ConsumerWidget {
  const RadiusSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(feedQueryProvider).radius;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final radius in SearchRadius.values) ...[
            if (radius != SearchRadius.values.first) const SizedBox(width: 8),
            _RadiusChip(
              label: radius.label,
              selected: selected == radius,
              onTap: () =>
                  ref.read(feedQueryProvider.notifier).setRadius(radius),
            ),
          ],
        ],
      ),
    );
  }
}

class _RadiusChip extends StatelessWidget {
  const _RadiusChip({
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
      color: selected ? AppColors.moss : AppColors.card,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.moss : AppColors.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.onAccent : AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
