import 'json_helpers.dart';

final class DivisionDto {
  const DivisionDto({required this.id, required this.name});

  factory DivisionDto.fromJson(Map<String, dynamic> json) {
    return DivisionDto(
      id: JsonHelpers.requireInt(json, 'id'),
      name: JsonHelpers.requireString(json, 'name'),
    );
  }

  final int id;
  final String name;
}

final class DeviceBindingDto {
  const DeviceBindingDto({required this.bound, required this.id});

  factory DeviceBindingDto.fromJson(Map<String, dynamic> json) {
    return DeviceBindingDto(
      bound: JsonHelpers.requireBool(json, 'bound'),
      id: JsonHelpers.optionalString(json, 'id'),
    );
  }

  final bool bound;
  final String? id;
}

final class MeResponseDto {
  const MeResponseDto({
    required this.id,
    required this.name,
    required this.nip,
    required this.active,
    required this.division,
    required this.device,
  });

  factory MeResponseDto.fromJson(Map<String, dynamic> json) {
    return MeResponseDto(
      id: JsonHelpers.requireInt(json, 'id'),
      name: JsonHelpers.requireString(json, 'name'),
      nip: JsonHelpers.requireString(json, 'nip'),
      active: JsonHelpers.requireBool(json, 'active'),
      division: DivisionDto.fromJson(JsonHelpers.requireMap(json, 'division')),
      device: DeviceBindingDto.fromJson(JsonHelpers.requireMap(json, 'device')),
    );
  }

  final int id;
  final String name;
  final String nip;
  final bool active;
  final DivisionDto division;
  final DeviceBindingDto device;
}
