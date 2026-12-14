import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/attendance/attendance_repository.dart';
import '../data/repositories/integrity/integrity_repository.dart';
import '../data/repositories/location/location_repository.dart';
import '../data/repositories/location/location_repository_impl.dart';
import '../data/services/device_signals_service.dart';
import '../data/services/location_service.dart';
import '../data/services/qr_capture/qr_capture_service.dart';
import '../data/services/qr_capture/simulated_qr_capture_service.dart';
import '../domain/use_cases/check_location_use_case.dart';
import '../domain/use_cases/submit_attendance_use_case.dart';
import '../domain/use_cases/verify_integrity_use_case.dart';
import '../ui/scan/widgets/mobile_scanner_preview.dart';
import 'app_foreground_notifier.dart';
import 'demo_attendance_repository.dart';

/// Runtime configuration indicating whether fake repositories are active.
@immutable
class AppConfig {
  const AppConfig({required this.useFakeRepositories});

  final bool useFakeRepositories;
}

List<SingleChildWidget> get _sharedProviders => [
  ChangeNotifierProvider<AppForegroundNotifier>(
    create: (_) => AppForegroundNotifier(),
  ),
  ChangeNotifierProvider<IntegrityRepository>(
    create: (_) => IntegrityRepository(),
  ),
  Provider<LocationService>(create: (_) => LocationService()),
  Provider<DeviceSignalsService>(create: (_) => DeviceSignalsService()),
  Provider<LocationRepository>(
    create: (context) => LocationRepositoryImpl(
      locationService: context.read(),
      deviceSignalsService: context.read(),
    ),
  ),
  Provider<CheckLocationUseCase>(
    create: (context) =>
        CheckLocationUseCase(locationRepository: context.read()),
  ),
  Provider<VerifyIntegrityUseCase>(
    create: (context) => VerifyIntegrityUseCase(
      checkLocationUseCase: context.read(),
      locationRepository: context.read(),
      integrityRepository: context.read(),
    ),
  ),
];

/// Dependencies using fake/local repositories for development and demos.
List<SingleChildWidget> get providersDevelopment => [
  Provider<AppConfig>.value(value: const AppConfig(useFakeRepositories: true)),
  ..._sharedProviders,
  Provider<QrCaptureService>(create: (_) => const SimulatedQrCaptureService()),
  Provider<QrScannerPreviewBuilder>.value(value: buildMobileScannerPreview),
  Provider<AttendanceRepository>(create: (_) => DemoAttendanceRepository()),
  Provider<SubmitAttendanceUseCase>(
    create: (context) => SubmitAttendanceUseCase(
      checkLocationUseCase: context.read(),
      integrityRepository: context.read(),
      attendanceRepository: context.read(),
    ),
  ),
];

/// Dependencies using remote API repositories for production.
List<SingleChildWidget> get providersRemote => [
  Provider<AppConfig>.value(value: const AppConfig(useFakeRepositories: false)),
  ..._sharedProviders,
];
