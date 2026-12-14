import '../../data/repositories/location/location_repository.dart';
import '../../utils/result.dart';
import '../models/device_signals.dart';
import '../models/location_fix.dart';
import '../models/location_verdict.dart';

final Stopwatch _defaultMonotonicStopwatch = Stopwatch()..start();

Duration defaultMonotonicClock() => _defaultMonotonicStopwatch.elapsed;

/// Evaluates location fixes and device signals against the anti-fake-GPS policy.
class CheckLocationUseCase {
  CheckLocationUseCase({
    required LocationRepository locationRepository,
    Duration Function()? monotonicClock,
  }) : _locationRepository = locationRepository,
       _monotonicClock = monotonicClock ?? defaultMonotonicClock;

  static const Duration maxFixAge = Duration(seconds: 30);

  final LocationRepository _locationRepository;
  final Duration Function() _monotonicClock;

  /// Acquires the current sample from [LocationRepository] and evaluates it.
  Future<Result<LocationVerdict>> call({
    bool allowPermissionRequest = true,
    Duration? timeoutOverride,
  }) async {
    final result = await _locationRepository.readLocationSample(
      allowPermissionRequest: allowPermissionRequest,
      timeoutOverride: timeoutOverride,
    );
    switch (result) {
      case Ok<LocationCheckSample>(:final value):
        return Result.ok(
          evaluateSample(value, currentMonotonic: _monotonicClock()),
        );
      case Error<LocationCheckSample>(:final error):
        return Result.error(error);
    }
  }

  /// Pure policy evaluation for a [LocationCheckSample].
  LocationVerdict evaluateSample(
    LocationCheckSample sample, {
    Duration? currentMonotonic,
  }) {
    return evaluate(
      fix: sample.fix,
      failureReason: sample.failureReason,
      signals: sample.signals,
      currentMonotonic: currentMonotonic,
    );
  }

  /// Pure policy table evaluation for unit tests and repository results.
  LocationVerdict evaluate({
    LocationFix? fix,
    LocationFailureReason? failureReason,
    required DeviceSignals signals,
    Duration? currentMonotonic,
  }) {
    if (failureReason != null) {
      return _rejectFailure(failureReason, fix: fix, signals: signals);
    }

    if (fix == null) {
      return _rejectFailure(
        LocationFailureReason.unavailable,
        signals: signals,
      );
    }

    if (fix.isMocked) {
      return LocationVerdict.rejected(
        reason: LocationRejectionReason.mockedFix,
        message: 'Lokasi terdeteksi berasal dari aplikasi lokasi tiruan.',
        guidance:
            'Matikan aplikasi pengubah lokasi (Fake GPS / lokasi tiruan) di perangkat Anda, lalu periksa ulang.',
        fix: fix,
        signals: signals,
      );
    }

    if (signals.mockLocationSwitch == true) {
      return LocationVerdict.rejected(
        reason: LocationRejectionReason.mockLocationSwitchOn,
        message:
            'Pengaturan "Izinkan lokasi tiruan" di perangkat masih dalam keadaan aktif.',
        guidance:
            'Buka Pengaturan > Opsi pengembang, nonaktifkan opsi "Izinkan lokasi tiruan", lalu coba lagi.',
        fix: fix,
        signals: signals,
      );
    }

    final receivedAt = fix.receivedAtMonotonic;
    if (receivedAt != null) {
      final monotonicNow = currentMonotonic ?? _monotonicClock();
      if (monotonicNow - receivedAt > maxFixAge) {
        return _rejectFailure(
          LocationFailureReason.staleFix,
          fix: fix,
          signals: signals,
        );
      }
    }

    return LocationVerdict.ok(
      fix: fix,
      signals: signals,
      message: 'Lokasi valid dan siap digunakan untuk absensi.',
    );
  }

  LocationVerdictRejected _rejectFailure(
    LocationFailureReason failure, {
    LocationFix? fix,
    required DeviceSignals signals,
  }) {
    final (reason, message, guidance) = switch (failure) {
      LocationFailureReason.serviceDisabled => (
        LocationRejectionReason.serviceDisabled,
        'Layanan lokasi (GPS) pada perangkat sedang mati.',
        'Aktifkan layanan lokasi (GPS) di pengaturan perangkat Anda, lalu coba lagi.',
      ),
      LocationFailureReason.permissionDenied => (
        LocationRejectionReason.permissionDenied,
        'Izin akses lokasi belum diberikan.',
        'Izinkan aplikasi ARSITA mengakses lokasi perangkat agar kehadiran dapat dicatat.',
      ),
      LocationFailureReason.permissionDeniedForever => (
        LocationRejectionReason.permissionDeniedForever,
        'Izin akses lokasi ditolak secara permanen.',
        'Buka Pengaturan aplikasi > Izin > Lokasi, lalu pilih "Izinkan saat aplikasi digunakan".',
      ),
      LocationFailureReason.approximateOnly => (
        LocationRejectionReason.approximateOnly,
        'Izin lokasi yang aktif hanya berupa perkiraan lokasi (tidak presisi).',
        'Buka Pengaturan aplikasi > Izin > Lokasi, lalu aktifkan opsi "Gunakan lokasi yang akurat".',
      ),
      LocationFailureReason.staleFix => (
        LocationRejectionReason.staleFix,
        'Data lokasi yang diterima sudah lebih dari 30 detik.',
        'Pastikan sinyal GPS stabil atau berpindah ke area terbuka, lalu periksa ulang.',
      ),
      LocationFailureReason.timeout => (
        LocationRejectionReason.timeout,
        'Waktu pencarian lokasi habis sebelum titik lokasi segar diterima.',
        'Pastikan GPS aktif dan sinyal memadai, lalu coba periksa ulang.',
      ),
      LocationFailureReason.unavailable => (
        LocationRejectionReason.unavailable,
        'Lokasi perangkat belum dapat dibaca saat ini.',
        'Periksa pengaturan lokasi perangkat Anda dan coba beberapa saat lagi.',
      ),
    };

    return LocationVerdictRejected(
      reason: reason,
      message: message,
      guidance: guidance,
      fix: fix,
      signals: signals,
    );
  }
}
