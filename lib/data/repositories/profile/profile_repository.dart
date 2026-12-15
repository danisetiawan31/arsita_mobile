import 'package:flutter/foundation.dart';

import '../../../domain/models/employee_profile.dart';
import '../../../utils/result.dart';

/// Source of truth for the signed-in employee profile (`/v1/me`).
abstract class ProfileRepository extends ChangeNotifier {
  EmployeeProfile? get profile;
  bool get isLoading;

  Future<Result<EmployeeProfile>> loadProfile({bool forceRefresh = false});
  void clear();
}
