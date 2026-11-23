import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/map/presentation/widgets/announcement_map.dart';

class PickLocationScreen extends StatefulWidget {
  const PickLocationScreen({super.key, this.initial});

  final GeoPoint? initial;

  @override
  State<PickLocationScreen> createState() => _PickLocationScreenState();
}

class _PickLocationScreenState extends State<PickLocationScreen> {
  late LatLng _point = LatLng(
    widget.initial?.latitude ?? 55.7558,
    widget.initial?.longitude ?? 37.6173,
  );

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Место на карте')),
      body: Column(
        children: [
          Expanded(
            child: AnnouncementMap(
              announcements: const [],
              selectedId: null,
              onSelected: (_) {},
              pick: _point,
              onTapPoint: (point) => setState(() => _point = point),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${_point.latitude.toStringAsFixed(5)}, ${_point.longitude.toStringAsFixed(5)}',
                  style: TextStyle(color: AppColors.ink.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 8),
                const Text('Нажмите на карту, чтобы перенести метку.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    context.pop(
                      GeoPoint(
                        latitude: _point.latitude,
                        longitude: _point.longitude,
                        district: widget.initial?.district,
                      ),
                    );
                  },
                  child: const Text('Использовать эту точку'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
