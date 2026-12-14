import 'package:flutter/foundation.dart';

import '../../../data/repositories/integrity/integrity_repository.dart';
import '../../../domain/use_cases/verify_integrity_use_case.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// ViewModel for the launch checking and blocked warning gate screens.
class LocationGateViewModel extends ChangeNotifier {
  LocationGateViewModel({
    required VerifyIntegrityUseCase verifyIntegrityUseCase,
    required IntegrityRepository integrityRepository,
  }) : _verifyIntegrityUseCase = verifyIntegrityUseCase,
       _integrityRepository = integrityRepository {
    startLaunchCheck = Command0(_startLaunchCheck);
    confirmPermissionExplanation = Command0(_confirmPermissionExplanation);
    recheck = Command0(_recheck);
  }

  final VerifyIntegrityUseCase _verifyIntegrityUseCase;
  final IntegrityRepository _integrityRepository;

  IntegrityRepository get integrity => _integrityRepository;

  bool _needsPermissionExplanation = false;
  bool get needsPermissionExplanation => _needsPermissionExplanation;

  late final Command0<void> startLaunchCheck;
  late final Command0<void> confirmPermissionExplanation;
  late final Command0<void> recheck;

  Future<Result<void>> _startLaunchCheck() async {
    final shouldExplain = await _verifyIntegrityUseCase
        .needsPermissionExplanation();
    if (shouldExplain) {
      _needsPermissionExplanation = true;
      notifyListeners();
      return const Result.ok(null);
    }
    await _verifyIntegrityUseCase.checkAtLaunch();
    return const Result.ok(null);
  }

  Future<Result<void>> _confirmPermissionExplanation() async {
    _needsPermissionExplanation = false;
    notifyListeners();
    await _verifyIntegrityUseCase.checkAtLaunch();
    return const Result.ok(null);
  }

  Future<Result<void>> _recheck() async {
    await _verifyIntegrityUseCase.recheckFromBlocked();
    return const Result.ok(null);
  }
}
