import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';

class PetMarker extends StatelessWidget {
  const PetMarker({
    super.key,
    required this.type,
    required this.selected,
    required this.label,
  });

  final AnnouncementType type;
  final bool selected;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = type == AnnouncementType.lost
        ? AppColors.lost
        : AppColors.found;
    final diameter = selected ? 40.0 : 34.0;
    return Semantics(
      button: true,
      label: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: selected ? 3 : 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(Icons.pets, size: 18, color: color),
          ),
          Icon(Icons.arrow_drop_down, size: 16, color: color),
        ],
      ),
    );
  }
}
