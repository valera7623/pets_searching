import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';

class AnnouncementTypeBadge extends StatelessWidget {
  const AnnouncementTypeBadge({super.key, required this.type});

  final AnnouncementType type;

  @override
  Widget build(BuildContext context) {
    final lost = type == AnnouncementType.lost;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: lost ? AppColors.lostSoft : AppColors.foundSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        type.title,
        style: TextStyle(
          color: lost ? AppColors.lost : AppColors.found,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
