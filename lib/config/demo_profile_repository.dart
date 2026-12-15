import '../data/repositories/profile/profile_repository.dart';
import '../domain/models/employee_profile.dart';
import '../utils/result.dart';

/// In-memory [ProfileRepository] for demo mode (`main_development.dart`).
class DemoProfileRepository extends ProfileRepository {
  static const EmployeeProfile _demoProfile = EmployeeProfile(
    id: 1001,
    name: 'Pegawai Simulasi',
    nip: 'SIM-1001',
    active: true,
    divisionId: 1,
    divisionName: 'Instalasi Rawat Jalan',
    deviceBound: true,
    boundDeviceId: 'DEMO-DEVICE-001',
  );

  EmployeeProfile? _profile;
  @override
  EmployeeProfile? get profile => _profile;

  @override
  bool get isLoading => false;

  @override
  Future<Result<EmployeeProfile>> loadProfile({
    bool forceRefresh = false,
  }) async {
    _profile ??= _demoProfile;
    notifyListeners();
    return Result.ok(_profile!);
  }

  @override
  void clear() {
    if (_profile == null) return;
    _profile = null;
    notifyListeners();
  }
}
