import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/attendance/attendance_repository.dart';
import '../data/repositories/attendance/remote_attendance_repository.dart';
import '../data/repositories/integrity/integrity_repository.dart';
import '../data/repositories/location/location_repository.dart';
import '../data/repositories/location/location_repository_impl.dart';
import '../data/repositories/profile/profile_repository.dart';
import '../data/repositories/profile/remote_profile_repository.dart';
import '../data/repositories/session/remote_session_repository.dart';
import '../data/repositories/session/session_repository.dart';
import '../data/services/api/api_client.dart';
import '../data/services/device_id_service.dart';
import '../data/services/device_signals_service.dart';
import '../data/services/location_service.dart';
import '../data/services/qr_capture/live_qr_capture_service.dart';
import '../data/services/qr_capture/qr_capture_service.dart';
import '../data/services/qr_capture/simulated_qr_capture_service.dart';
import '../data/services/secure_store.dart';
import '../domain/use_cases/check_location_use_case.dart';
import '../domain/use_cases/submit_attendance_use_case.dart';
import '../domain/use_cases/verify_integrity_use_case.dart';
import '../ui/scan/widgets/mobile_scanner_preview.dart';
import '../utils/wib_time.dart';
import 'app_config.dart';
import 'app_foreground_notifier.dart';
import 'demo_attendance_repository.dart';
import 'demo_profile_repository.dart';
import 'demo_session_repository.dart';

export 'app_config.dart';

List<SingleChildWidget> get _sharedProviders => [
  ChangeNotifierProvider<AppForegroundNotifier>(
    create: (_) => AppForegroundNotifier(),
  ),
  ChangeNotifierProvider<ServerClock>(create: (_) => ServerClock()),
  ChangeNotifierProvider<IntegrityRepository>(
    create: (_) => IntegrityRepository(),
  ),
  Provider<LocationService>(create: (_) => LocationService()),
  Provider<DeviceSignalsService>(create: (_) => DeviceSignalsService()),
  Provider<SecureStore>(create: (_) => FlutterSecureStore()),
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
  Provider<AppConfig>.value(
    value: AppConfig.fromEnvironment(useFakeRepositories: true),
  ),
  ..._sharedProviders,
  ChangeNotifierProvider<SessionRepository>(
    create: (context) =>
        DemoSessionRepository(serverClock: context.read<ServerClock>()),
  ),
  ChangeNotifierProvider<ProfileRepository>(
    create: (_) => DemoProfileRepository(),
  ),
  Provider<QrCaptureService>(create: (_) => const SimulatedQrCaptureService()),
  Provider<QrScannerPreviewBuilder>.value(value: buildMobileScannerPreview),
  Provider<AttendanceRepository>(
    create: (context) =>
        DemoAttendanceRepository(serverClock: context.read<ServerClock>()),
  ),
  Provider<SubmitAttendanceUseCase>(
    create: (context) => SubmitAttendanceUseCase(
      checkLocationUseCase: context.read(),
      integrityRepository: context.read(),
      attendanceRepository: context.read(),
    ),
  ),
];

/// Dependencies using remote API repositories for production.
List<SingleChildWidget> get providersRemote {
  final config = AppConfig.fromEnvironment(useFakeRepositories: false);
  final baseUri = config.baseUri;

  return [
    Provider<AppConfig>.value(value: config),
    ..._sharedProviders,
    Provider<DeviceIdService>(
      create: (context) => DeviceIdService(
        secureStore: context.read(),
        appConfig: context.read(),
      ),
    ),
    if (baseUri != null) ...[
      Provider<ApiAuthBridge>(create: (_) => ApiAuthBridge()),
      Provider<ApiClient>(
        create: (context) {
          final bridge = context.read<ApiAuthBridge>();
          return ApiClient(
            baseUri: baseUri,
            tokenProvider: () => bridge.token,
            deviceIdProvider: () => bridge.deviceId,
            onSessionLost: (error) => bridge.onSessionLost?.call(error),
            serverClock: context.read<ServerClock>(),
          );
        },
        dispose: (_, client) => client.dispose(),
      ),
      ChangeNotifierProvider<SessionRepository>(
        create: (context) => RemoteSessionRepository(
          apiClient: context.read(),
          secureStore: context.read(),
          deviceIdService: context.read(),
          serverClock: context.read(),
          authBridge: context.read(),
        ),
      ),
      ChangeNotifierProvider<ProfileRepository>(
        create: (context) => RemoteProfileRepository(apiClient: context.read()),
      ),
      Provider<QrCaptureService>(create: (_) => LiveQrCaptureService()),
      Provider<QrScannerPreviewBuilder>.value(value: buildMobileScannerPreview),
      Provider<AttendanceRepository>(
        create: (context) =>
            RemoteAttendanceRepository(apiClient: context.read()),
      ),
      Provider<SubmitAttendanceUseCase>(
        create: (context) => SubmitAttendanceUseCase(
          checkLocationUseCase: context.read(),
          integrityRepository: context.read(),
          attendanceRepository: context.read(),
        ),
      ),
    ],
  ];
}
