import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/announcements/data/breed/fallback_breed_recognition_service.dart';
import 'package:searching_for_pets/features/announcements/data/breed/http_breed_recognition_service.dart';
import 'package:searching_for_pets/features/announcements/data/breed/tflite_breed_recognition_service.dart';
import 'package:searching_for_pets/features/announcements/domain/services/breed_recognition_service.dart';
import 'package:searching_for_pets/features/create_announcement/data/device_location_service.dart';

final deviceLocationProvider = Provider<DeviceLocationService>((ref) {
  return const DeviceLocationService();
});

final breedRecognitionProvider = Provider<BreedRecognitionService>((ref) {
  final local = TfliteBreedRecognitionService();
  ref.onDispose(local.dispose);
  return FallbackBreedRecognitionService(
    local: local,
    remote: HttpBreedRecognitionService(),
  );
});
