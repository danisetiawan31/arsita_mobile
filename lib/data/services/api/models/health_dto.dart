import 'json_helpers.dart';

final class HealthResponseDto {
  const HealthResponseDto({required this.status, required this.writesEnabled});

  factory HealthResponseDto.fromJson(Map<String, dynamic> json) {
    return HealthResponseDto(
      status: JsonHelpers.requireString(json, 'status'),
      writesEnabled: JsonHelpers.requireBool(json, 'writes_enabled'),
    );
  }

  final String status;
  final bool writesEnabled;
}

final class StaffSchemaDto {
  const StaffSchemaDto({
    required this.ready,
    required this.missingTables,
    required this.missingColumns,
  });

  factory StaffSchemaDto.fromJson(Map<String, dynamic> json) {
    return StaffSchemaDto(
      ready: JsonHelpers.requireBool(json, 'ready'),
      missingTables: JsonHelpers.requireStringList(json, 'missing_tables'),
      missingColumns: JsonHelpers.requireStringList(json, 'missing_columns'),
    );
  }

  final bool ready;
  final List<String> missingTables;
  final List<String> missingColumns;
}

final class ReadyResponseDto {
  const ReadyResponseDto({
    required this.status,
    required this.writesEnabled,
    required this.staffSchema,
  });

  factory ReadyResponseDto.fromJson(Map<String, dynamic> json) {
    return ReadyResponseDto(
      status: JsonHelpers.requireString(json, 'status'),
      writesEnabled: JsonHelpers.requireBool(json, 'writes_enabled'),
      staffSchema: StaffSchemaDto.fromJson(
        JsonHelpers.requireMap(json, 'staff_schema'),
      ),
    );
  }

  final String status;
  final bool writesEnabled;
  final StaffSchemaDto staffSchema;
}
