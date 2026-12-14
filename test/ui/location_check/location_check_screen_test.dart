import 'package:arsita_mobile/domain/models/device_signals.dart';
import 'package:arsita_mobile/domain/models/location_fix.dart';
import 'package:arsita_mobile/domain/models/location_verdict.dart';
import 'package:arsita_mobile/domain/use_cases/check_location_use_case.dart';
import 'package:arsita_mobile/ui/location_check/view_models/location_check_viewmodel.dart';
import 'package:arsita_mobile/ui/location_check/widgets/location_check_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_location_repository.dart';

void main() {
  group('LocationCheckScreen', () {
    testWidgets('runs check on load and renders accepted verdict and signals', (
      tester,
    ) async {
      final repository = FakeLocationRepository();
      repository.setSample(
        LocationCheckSample(
          fix: LocationFix(
            latitude: -6.175392,
            longitude: 106.827153,
            accuracyMeters: 6.4,
            timestamp: DateTime.now(),
            isMocked: false,
            sampleCount: 3,
          ),
          signals: const DeviceSignals(
            developerOptions: true,
            adbEnabled: false,
            mockLocationSwitch: null,
            sdkInt: 33,
          ),
        ),
      );
      final viewModel = LocationCheckViewModel(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: repository,
        ),
        locationRepository: repository,
      );

      await tester.pumpWidget(
        MaterialApp(home: LocationCheckScreen(viewModel: viewModel)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lokasi Diterima'), findsOneWidget);
      expect(find.text('6.4 m'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Nonaktif'), findsOneWidget);
      expect(find.text('API 33'), findsOneWidget);
      expect(repository.readCalls, 1);
      expect(repository.lastAllowPermissionRequest, isTrue);
    });

    testWidgets(
      'shows rejection guidance and settings action when GPS is off',
      (tester) async {
        final repository = FakeLocationRepository();
        repository.setSample(
          const LocationCheckSample(
            failureReason: LocationFailureReason.serviceDisabled,
            signals: DeviceSignals.unknown(),
          ),
        );
        final viewModel = LocationCheckViewModel(
          checkLocationUseCase: CheckLocationUseCase(
            locationRepository: repository,
          ),
          locationRepository: repository,
        );

        await tester.pumpWidget(
          MaterialApp(home: LocationCheckScreen(viewModel: viewModel)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lokasi Ditolak'), findsOneWidget);
        await tester.tap(find.text('Buka Pengaturan Lokasi'));
        await tester.pump();
        expect(repository.openLocationSettingsCalls, 1);
      },
    );

    testWidgets('re-checks location when Periksa Ulang is tapped', (
      tester,
    ) async {
      final repository = FakeLocationRepository();
      repository.setSample(
        const LocationCheckSample(
          failureReason: LocationFailureReason.serviceDisabled,
          signals: DeviceSignals.unknown(),
        ),
      );
      final viewModel = LocationCheckViewModel(
        checkLocationUseCase: CheckLocationUseCase(
          locationRepository: repository,
        ),
        locationRepository: repository,
      );

      await tester.pumpWidget(
        MaterialApp(home: LocationCheckScreen(viewModel: viewModel)),
      );
      await tester.pumpAndSettle();
      expect(repository.readCalls, 1);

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
          signals: const DeviceSignals(developerOptions: false, sdkInt: 33),
        ),
      );

      await tester.tap(find.text('Periksa Ulang'));
      await tester.pumpAndSettle();

      expect(repository.readCalls, 2);
      expect(repository.lastAllowPermissionRequest, isTrue);
      expect(find.text('Lokasi Diterima'), findsOneWidget);
    });
  });
}
