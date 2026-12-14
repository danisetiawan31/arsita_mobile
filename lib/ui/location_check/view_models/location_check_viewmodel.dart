import 'package:flutter/foundation.dart';

import '../../../data/repositories/location/location_repository.dart';
import '../../../domain/models/location_verdict.dart';
import '../../../domain/use_cases/check_location_use_case.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// ViewModel driving the Phase 1b location integrity test screen.
class LocationCheckViewModel extends ChangeNotifier {
  LocationCheckViewModel({
    required CheckLocationUseCase checkLocationUseCase,
    required LocationRepository locationRepository,
  }) : _checkLocationUseCase = checkLocationUseCase,
       _locationRepository = locationRepository {
    checkLocation = Command1<LocationVerdict, bool>(_checkLocation);
    openAppSettings = Command0(_openAppSettings);
    openLocationSettings = Command0(_openLocationSettings);
  }

  final CheckLocationUseCase _checkLocationUseCase;
  final LocationRepository _locationRepository;

  /// Runs a location check; argument is `allowPermissionRequest`.
  late final Command1<LocationVerdict, bool> checkLocation;
  late final Command0<bool> openAppSettings;
  late final Command0<bool> openLocationSettings;

  LocationVerdict? _verdict;
  LocationVerdict? get verdict => _verdict;

  Future<Result<LocationVerdict>> _checkLocation(
    bool allowPermissionRequest,
  ) async {
    final result = await _checkLocationUseCase(
      allowPermissionRequest: allowPermissionRequest,
    );
    switch (result) {
      case Ok<LocationVerdict>(:final value):
        _verdict = value;
        notifyListeners();
      case Error<LocationVerdict>():
        break;
    }
    return result;
  }

  Future<Result<bool>> _openAppSettings() async {
    final opened = await _locationRepository.openAppSettings();
    return Result.ok(opened);
  }

  Future<Result<bool>> _openLocationSettings() async {
    final opened = await _locationRepository.openLocationSettings();
    return Result.ok(opened);
  }
}
