import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

class DeviceLocationService {
  const DeviceLocationService();

  Future<GeoPoint?> current() async {
    try {
      await Permission.locationWhenInUse.request();
    } on Object {
      // На части платформ permission_handler не умеет запрашивать геолокацию.
    }

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on Object {
      return null;
    }
  }
}
