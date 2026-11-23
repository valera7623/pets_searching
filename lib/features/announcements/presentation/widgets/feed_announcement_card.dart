import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/core/utils/formatters.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/shared/widgets/animal_photo.dart';
import 'package:searching_for_pets/shared/widgets/announcement_type_badge.dart';

class FeedAnnouncementCard extends StatelessWidget {
  const FeedAnnouncementCard({
    super.key,
    required this.announcement,
    this.distanceLabel,
  });

  final Announcement announcement;
  final String? distanceLabel;

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    final photo = announcement.photoUrls.isEmpty
        ? null
        : announcement.photoUrls.first;
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/announcements/${announcement.id}'),
        child: Semantics(
          button: true,
          label: announcement.title,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 104,
                    height: 104,
                    child: AnimalPhoto(
                      source: photo,
                      species: announcement.animal.species,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AnnouncementTypeBadge(type: announcement.type),
                          if (announcement.status ==
                              AnnouncementStatus.resolved) ...[
                            const SizedBox(width: 6),
                            Text(
                              announcement.status.title,
                              style: TextStyle(
                                color: AppColors.found,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        announcement.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          announcement.location.districtLabel,
                          formatAnnouncementDate(announcement.createdAt),
                          if (distanceLabel != null) distanceLabel,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink.withValues(alpha: 0.62),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        announcement.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink.withValues(alpha: 0.78),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
