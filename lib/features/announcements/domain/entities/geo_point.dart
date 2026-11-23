class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.district,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String? district;
  final String? address;

  String get districtLabel {
    final value = district?.trim();
    if (value == null || value.isEmpty) return 'Район не указан';
    return value;
  }

  GeoPoint copyWith({
    double? latitude,
    double? longitude,
    String? district,
    String? address,
  }) {
    return GeoPoint(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      district: district ?? this.district,
      address: address ?? this.address,
    );
  }
}
