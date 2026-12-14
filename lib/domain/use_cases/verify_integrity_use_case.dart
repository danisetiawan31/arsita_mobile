import '../../data/repositories/integrity/integrity_repository.dart';
import '../../data/repositories/location/location_repository.dart';
import '../../utils/result.dart';
import '../models/location_verdict.dart';
import 'check_location_use_case.dart';

/// Coordinates launch, resume, and blocked-screen integrity checks against [IntegrityRepository].
class VerifyIntegrityUseCase {
  VerifyIntegrityUseCase({
    required CheckLocationUseCase checkLocationUseCase,
    required LocationRepository locationRepository,
    required IntegrityRepository integrityRepository,
    this.launchTimeout = const Duration(seconds: 6),
  }) : _checkLocationUseCase = checkLocationUseCase,
       _locationRepository = locationRepository,
       _integrityRepository = integrityRepository;

  final CheckLocationUseCase _checkLocationUseCase;
  final LocationRepository _locationRepository;
  final IntegrityRepository _integrityRepository;
  final Duration launchTimeout;

  Future<bool> needsPermissionExplanation() =>
      _locationRepository.needsPermissionExplanation();

  /// Runs the startup check with a 6-second timeout.
  Future<void> checkAtLaunch() async {
    final result = await _checkLocationUseCase(
      allowPermissionRequest: true,
      timeoutOverride: launchTimeout,
    );
    _applyResult(result);
  }

  /// Runs a silent resume check without requesting permissions or showing a splash.
  Future<void> checkOnResume() async {
    if (_integrityRepository.status == IntegrityStatus.checking) {
      return;
    }
    final result = await _checkLocationUseCase(
      allowPermissionRequest: false,
      timeoutOverride: launchTimeout,
    );
    _applyResult(result);
  }

  /// Re-checks from the blocked warning screen when the user taps "Periksa ulang".
  Future<void> recheckFromBlocked() async {
    _integrityRepository.setRechecking(true);
    try {
      final result = await _checkLocationUseCase(allowPermissionRequest: true);
      _applyResult(result);
    } catch (error) {
      _integrityRepository.reportError(error);
    }
  }

  void _applyResult(Result<LocationVerdict> result) {
    switch (result) {
      case Ok<LocationVerdict>(:final value):
        _integrityRepository.reportVerdict(value);
      case Error<LocationVerdict>(:final error):
        _integrityRepository.reportError(error);
    }
  }
}
