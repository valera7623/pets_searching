import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/core/utils/formatters.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/shared/widgets/animal_photo.dart';
import 'package:searching_for_pets/shared/widgets/announcement_type_badge.dart';

class AnnouncementPreviewCard extends StatelessWidget {
  const AnnouncementPreviewCard({
    super.key,
    required this.announcement,
    required this.onClose,
  });

  final Announcement announcement;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final photo = announcement.photoUrls.isEmpty
        ? null
        : announcement.photoUrls.first;
    return Material(
      color: AppColors.card,
      elevation: 8,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/announcements/${announcement.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 72,
                  height: 72,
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
                    AnnouncementTypeBadge(type: announcement.type),
                    const SizedBox(height: 6),
                    Text(
                      announcement.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${announcement.location.districtLabel} · ${formatAnnouncementDate(announcement.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink.withValues(alpha: 0.65),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Закрыть',
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
