// flutter_map 8 всё ещё читает Theme и Text из устаревшего
// package:flutter/material.dart. Оболочка приложения на material_ui.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart' as map_theme;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/announcement.dart';
import 'package:searching_for_pets/features/map/presentation/widgets/pet_marker.dart';

/// Карта объявлений.
///
/// На старте это OpenStreetMap: точки и кластеры работают без ключей
/// Яндекса или Google. Замена провайдера ограничена этим виджетом.
class AnnouncementMap extends StatelessWidget {
  const AnnouncementMap({
    super.key,
    required this.announcements,
    required this.selectedId,
    required this.onSelected,
    this.onTapPoint,
    this.pick,
    this.interactive = true,
    this.mapController,
    this.userLocation,
    this.radiusKm,
    this.onMapReady,
  });

  final List<Announcement> announcements;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final ValueChanged<LatLng>? onTapPoint;
  final LatLng? pick;
  final bool interactive;
  final MapController? mapController;
  final LatLng? userLocation;
  final double? radiusKm;
  final VoidCallback? onMapReady;

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      for (final announcement in announcements)
        Marker(
          key: ValueKey(announcement.id),
          point: LatLng(
            announcement.location.latitude,
            announcement.location.longitude,
          ),
          width: 46,
          height: 58,
          alignment: Alignment.topCenter,
          child: PetMarker(
            type: announcement.type,
            selected: announcement.id == selectedId,
            label: announcement.title,
          ),
        ),
      if (pick != null)
        Marker(
          point: pick!,
          width: 28,
          height: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bubble,
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                BorderSide(color: Colors.white, width: 3),
              ),
            ),
          ),
        ),
    ];

    return map_theme.Theme(
      data: map_theme.ThemeData(
        useMaterial3: true,
        colorScheme: map_theme.ColorScheme.fromSeed(seedColor: AppColors.moss),
      ),
      child: FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter: pick ?? userLocation ?? const LatLng(55.7558, 37.6173),
          initialZoom: pick == null ? 11.6 : 15,
          backgroundColor: const Color(0xFFE7E1D6),
          minZoom: 3,
          maxZoom: 18,
          onTap: onTapPoint == null ? null : (_, point) => onTapPoint!(point),
          onMapReady: onMapReady,
          interactionOptions: InteractionOptions(
            flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'ru.pets.search.searching_for_pets',
          ),
          if (userLocation != null && radiusKm != null)
            CircleLayer(
              circles: [
                CircleMarker(
                  point: userLocation!,
                  radius: radiusKm! * 1000,
                  useRadiusInMeter: true,
                  color: const Color(0x332F6B50),
                  borderStrokeWidth: 2,
                  borderColor: const Color(0xFF2F6B50),
                ),
              ],
            ),
          if (announcements.isEmpty && pick != null)
            MarkerLayer(markers: markers)
          else
            MarkerClusterLayerWidget(
              options: MarkerClusterLayerOptions(
                maxClusterRadius: 52,
                size: const Size(44, 44),
                markers: markers,
                disableClusteringAtZoom: 15,
                centerMarkerOnClick: false,
                showPolygon: false,
                onMarkerTap: (marker) {
                  final key = marker.key;
                  if (key is ValueKey<String>) onSelected(key.value);
                },
                builder: (context, clusterMarkers) {
                  return DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.bubble,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${clusterMarkers.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SimpleAttributionWidget(
            alignment: Alignment.bottomLeft,
            source: map_theme.Text('OpenStreetMap'),
          ),
        ],
      ),
    );
  }
}
