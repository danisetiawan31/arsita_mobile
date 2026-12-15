/// Immutable employee profile domain model returned by `/v1/me`.
final class EmployeeProfile {
  const EmployeeProfile({
    required this.id,
    required this.name,
    required this.nip,
    required this.active,
    required this.divisionId,
    required this.divisionName,
    required this.deviceBound,
    this.boundDeviceId,
  });

  final int id;
  final String name;
  final String nip;
  final bool active;
  final int divisionId;
  final String divisionName;
  final bool deviceBound;
  final String? boundDeviceId;
}
