import 'json_helpers.dart';

final class AttendanceLocationDto {
  const AttendanceLocationDto({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radius,
  });

  factory AttendanceLocationDto.fromJson(Map<String, dynamic> json) {
    return AttendanceLocationDto(
      id: JsonHelpers.requireInt(json, 'id'),
      name: JsonHelpers.requireString(json, 'name'),
      lat: JsonHelpers.requireDouble(json, 'lat'),
      lng: JsonHelpers.requireDouble(json, 'lng'),
      radius: JsonHelpers.requireDouble(json, 'radius'),
    );
  }

  final int id;
  final String name;
  final double lat;
  final double lng;
  final double radius;
}

final class LocationsResponseDto {
  const LocationsResponseDto({required this.locations});

  factory LocationsResponseDto.fromJson(Map<String, dynamic> json) {
    return LocationsResponseDto(
      locations: JsonHelpers.requireObjectList(
        json,
        'locations',
        AttendanceLocationDto.fromJson,
      ),
    );
  }

  final List<AttendanceLocationDto> locations;
}
