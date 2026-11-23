import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/feed_providers.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/user_location_provider.dart';
import 'package:searching_for_pets/features/announcements/presentation/widgets/radius_selector.dart';
import 'package:searching_for_pets/features/announcements/presentation/widgets/search_filters_sheet.dart';
import 'package:searching_for_pets/features/map/presentation/providers/map_providers.dart';
import 'package:searching_for_pets/features/map/presentation/widgets/announcement_map.dart';
import 'package:searching_for_pets/features/map/presentation/widgets/announcement_preview_card.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _map = MapController();
  var _mapReady = false;
  var _centered = false;
  GeoPoint? _pendingCenter;
  double _pendingZoom = 12;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestLocation());
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _requestLocation() async {
    final point = await ref.read(userLocationProvider.notifier).ensure();
    _center(point);
  }

  Future<void> _goToMe() async {
    final point = await ref.read(userLocationProvider.notifier).refresh();
    if (!mounted) return;
    if (point == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Геолокация недоступна. Показаны все объявления, без радиуса.',
          ),
        ),
      );
      return;
    }
    _centered = false;
    _center(point, zoom: 13);
  }

  void _center(GeoPoint? point, {double zoom = 12}) {
    if (point == null || _centered || !mounted) return;
    _pendingCenter = point;
    _pendingZoom = zoom;
    if (!_mapReady) return;
    _centered = true;
    _map.move(LatLng(point.latitude, point.longitude), zoom);
  }

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    final announcements = ref.watch(filteredAnnouncementsProvider);
    final selected = ref.watch(selectedAnnouncementProvider);
    final selectedId = ref.watch(selectedAnnouncementIdProvider);
    final query = ref.watch(feedQueryProvider);
    final origin = ref.watch(userLocationProvider).value;

    ref.listen(filteredAnnouncementsProvider, (previous, next) {
      final id = ref.read(selectedAnnouncementIdProvider);
      final items = next.asData?.value;
      if (id != null && items != null && !items.any((item) => item.id == id)) {
        ref.read(selectedAnnouncementIdProvider.notifier).select(null);
      }
    });

    return announcements.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          Center(child: Text('Не удалось открыть объявления\n$error')),
      data: (items) {
        final user = origin == null
            ? null
            : LatLng(origin.latitude, origin.longitude);
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: 'Карта объявлений',
                child: AnnouncementMap(
                  announcements: items,
                  selectedId: selectedId,
                  mapController: _map,
                  userLocation: user,
                  radiusKm: origin == null ? null : query.radius.km,
                  onMapReady: () {
                    _mapReady = true;
                    final point = _pendingCenter;
                    if (point != null && !_centered) {
                      _centered = true;
                      _map.move(
                        LatLng(point.latitude, point.longitude),
                        _pendingZoom,
                      );
                    }
                  },
                  onSelected: (id) => ref
                      .read(selectedAnnouncementIdProvider.notifier)
                      .select(id),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _MapHeader(
                      count: items.length,
                      radiusLabel: origin == null || query.radius.km == null
                          ? null
                          : query.radius.label,
                      filtersOn: query.hasActiveFilters,
                      onFilters: () => showSearchFilters(context),
                    ),
                    const SizedBox(height: 10),
                    const RadiusSelector(),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: selected == null ? 16 : 132,
              child: FloatingActionButton.small(
                tooltip: 'Моё местоположение',
                backgroundColor: AppColors.card,
                foregroundColor: AppColors.moss,
                onPressed: _goToMe,
                child: const Icon(Icons.my_location),
              ),
            ),
            if (selected != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: AnnouncementPreviewCard(
                  announcement: selected,
                  onClose: () => ref
                      .read(selectedAnnouncementIdProvider.notifier)
                      .select(null),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MapHeader extends StatelessWidget {
  const _MapHeader({
    required this.count,
    required this.filtersOn,
    required this.onFilters,
    this.radiusLabel,
  });

  final int count;
  final String? radiusLabel;
  final bool filtersOn;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    final place = radiusLabel == null ? 'на карте' : 'в радиусе $radiusLabel';
    return Material(
      color: AppColors.card,
      elevation: 3,
      shadowColor: const Color(0x22000000),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.moss,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.pets, color: AppColors.onAccent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Поиск животных',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  Text(
                    '$count ${_announcementWord(count)} $place',
                    style: TextStyle(
                      color: AppColors.ink.withValues(alpha: 0.62),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Фильтры',
              onPressed: onFilters,
              icon: Icon(
                filtersOn ? Icons.filter_alt : Icons.filter_alt_outlined,
                color: AppColors.moss,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _announcementWord(int count) {
  final mod10 = count % 10;
  final mod100 = count % 100;
  if (mod10 == 1 && mod100 != 11) return 'объявление';
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
    return 'объявления';
  }
  return 'объявлений';
}
