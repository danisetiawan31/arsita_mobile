import '../../../domain/models/employee_profile.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/models/profile_dto.dart';
import 'profile_repository.dart';

/// API-backed [ProfileRepository] with in-memory caching cleared on sign-out.
class RemoteProfileRepository extends ProfileRepository {
  RemoteProfileRepository({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;

  EmployeeProfile? _profile;
  @override
  EmployeeProfile? get profile => _profile;

  bool _isLoading = false;
  @override
  bool get isLoading => _isLoading;

  @override
  Future<Result<EmployeeProfile>> loadProfile({
    bool forceRefresh = false,
  }) async {
    final cached = _profile;
    if (cached != null && !forceRefresh) {
      return Result.ok(cached);
    }

    _isLoading = true;
    notifyListeners();

    final result = await _apiClient.get(
      '/v1/me',
      fromJson: MeResponseDto.fromJson,
    );

    _isLoading = false;

    switch (result) {
      case Ok<MeResponseDto>(:final value):
        final loaded = EmployeeProfile(
          id: value.id,
          name: value.name,
          nip: value.nip,
          active: value.active,
          divisionId: value.division.id,
          divisionName: value.division.name,
          deviceBound: value.device.bound,
          boundDeviceId: value.device.id,
        );
        _profile = loaded;
        notifyListeners();
        return Result.ok(loaded);
      case Error<MeResponseDto>(:final error):
        notifyListeners();
        return Result.error(error);
    }
  }

  @override
  void clear() {
    if (_profile == null && !_isLoading) return;
    _profile = null;
    _isLoading = false;
    notifyListeners();
  }
}
