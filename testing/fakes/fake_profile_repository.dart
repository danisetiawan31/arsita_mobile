import 'package:arsita_mobile/data/repositories/profile/profile_repository.dart';
import 'package:arsita_mobile/domain/models/employee_profile.dart';
import 'package:arsita_mobile/utils/result.dart';

/// Configurable fake [ProfileRepository] for tests.
class FakeProfileRepository extends ProfileRepository {
  FakeProfileRepository({EmployeeProfile? initialProfile})
    : _profile = initialProfile;

  EmployeeProfile? _profile;
  @override
  EmployeeProfile? get profile => _profile;

  @override
  bool isLoading = false;

  Result<EmployeeProfile>? nextResult;
  int loadCalls = 0;

  @override
  Future<Result<EmployeeProfile>> loadProfile({
    bool forceRefresh = false,
  }) async {
    loadCalls++;
    if (_profile != null && !forceRefresh && nextResult == null) {
      return Result.ok(_profile!);
    }
    final res =
        nextResult ??
        const Result.ok(
          EmployeeProfile(
            id: 1,
            name: 'Pegawai Uji',
            nip: '19900101',
            active: true,
            divisionId: 10,
            divisionName: 'IGD',
            deviceBound: true,
            boundDeviceId: 'FAKE-DEVICE-001',
          ),
        );
    if (res is Ok<EmployeeProfile>) {
      _profile = res.value;
    }
    notifyListeners();
    return res;
  }

  @override
  void clear() {
    _profile = null;
    notifyListeners();
  }
}
