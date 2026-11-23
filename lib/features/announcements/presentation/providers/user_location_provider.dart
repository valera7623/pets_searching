import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';
import 'package:searching_for_pets/features/create_announcement/data/device_location_service.dart';

/// Текущая точка пользователя. Пока разрешение не запрошено, значение null
/// и радиус не сужает выдачу.
class UserLocationController extends AsyncNotifier<GeoPoint?> {
  var _asked = false;

  @override
  Future<GeoPoint?> build() async => null;

  /// Первый заход на карту или в ленту.
  Future<GeoPoint?> ensure() {
    if (_asked) return Future.value(state.value);
    _asked = true;
    return refresh();
  }

  Future<GeoPoint?> refresh() async {
    final point = await const DeviceLocationService().current();
    state = AsyncData(point);
    return point;
  }
}

final userLocationProvider =
    AsyncNotifierProvider<UserLocationController, GeoPoint?>(
      UserLocationController.new,
    );
