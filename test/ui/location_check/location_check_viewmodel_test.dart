import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/ui/location_check/view_models/location_check_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_location_repository.dart';

void main() {
  group('LocationCheckViewModel', () {
    late FakeLocationRepository repository;
    late LocationCheckViewModel viewModel;

    setUp(() {
      repository = FakeLocationRepository();
      viewModel = LocationCheckViewModel(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: repository,
        ),
        locationRepository: repository,
      );
    });

    test('stores verdict after checkLocation succeeds', () async {
      repository.setSample(
        LocationCheckSample(
          fix: LocationFix(
            latitude: -6.175392,
            longitude: 106.827153,
            accuracyMeters: 5.0,
            timestamp: DateTime.now(),
            isMocked: false,
            sampleCount: 3,
          ),
          signals: const DeviceSignals(developerOptions: true, sdkInt: 33),
        ),
      );

      await viewModel.checkLocation.execute(true);

      expect(viewModel.checkLocation.completed, isTrue);
      expect(viewModel.verdict, isA<LocationVerdictOk>());
      expect(viewModel.verdict!.signals.developerOptions, isTrue);
    });

    test('exposes command error when repository returns error', () async {
      repository.setError(Exception('boom'));

      await viewModel.checkLocation.execute(true);

      expect(viewModel.checkLocation.error, isTrue);
      expect(viewModel.verdict, isNull);
    });

    test('delegates settings commands to repository', () async {
      await viewModel.openAppSettings.execute();
      await viewModel.openLocationSettings.execute();

      expect(repository.openAppSettingsCalls, 1);
      expect(repository.openLocationSettingsCalls, 1);
    });
  });
}
