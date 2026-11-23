import 'dart:math' as math;

import 'package:searching_for_pets/features/announcements/domain/entities/geo_point.dart';

/// Расстояние по сфере (формула гаверсинусов), километры.
///
/// Земля считается шаром радиусом 6371 км. Для городских дистанций
/// погрешность меньше, чем точность бытовой геолокации.
double distanceKm(GeoPoint from, GeoPoint to) {
  const earthKm = 6371.0;
  final lat1 = _rad(from.latitude);
  final lat2 = _rad(to.latitude);
  final dLat = _rad(to.latitude - from.latitude);
  final dLon = _rad(to.longitude - from.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
  return 2 * earthKm * math.asin(math.min(1, math.sqrt(h.toDouble())));
}

String formatDistanceKm(double km) {
  if (km < 1) {
    final meters = (km * 1000).round().clamp(1, 999);
    return '$meters м';
  }
  final text = km.toStringAsFixed(1).replaceAll('.', ',');
  return '$text км';
}

double _rad(double degrees) => degrees * math.pi / 180;
