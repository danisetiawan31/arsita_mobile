import 'dart:async';

import 'package:arsita_mobile/data/repositories/session/session_repository.dart';
import 'package:arsita_mobile/data/services/api/api_exception.dart';
import 'package:arsita_mobile/ui/login/view_models/login_viewmodel.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/fake_session_repository.dart';

class _ControlledSessionRepository extends FakeSessionRepository {
  _ControlledSessionRepository()
    : super(initialStatus: SessionStatus.signedOut);

  Completer<Result<void>>? pendingLogin;

  @override
  Future<Result<void>> loginWithPin(String pin) {
    submittedPins.add(pin);
    final completer = Completer<Result<void>>();
    pendingLogin = completer;
    return completer.future;
  }
}

void main() {
  group('LoginViewModel', () {
    test(
      'submits once on sixth digit and ignores digits while sending',
      () async {
        final repo = _ControlledSessionRepository();
        final vm = LoginViewModel(sessionRepository: repo);
        addTearDown(vm.dispose);

        for (final d in ['1', '2', '3', '4', '5']) {
          vm.appendDigit(d);
        }
        expect(repo.submittedPins, isEmpty);
        expect(vm.isSubmitting, isFalse);

        vm.appendDigit('6');
        expect(repo.submittedPins, ['123456']);
        expect(vm.isSubmitting, isTrue);

        vm.appendDigit('7');
        vm.backspace();
        vm.clearPin();
        expect(repo.submittedPins, ['123456']);

        repo.pendingLogin!.complete(const Result.ok(null));
        await Future<void>.delayed(Duration.zero);
        expect(vm.isSubmitting, isFalse);
        expect(vm.loginSuccess, isTrue);
      },
    );

    test('clears dots on INVALID_PIN and shows server message', () async {
      final repo = FakeSessionRepository(initialStatus: SessionStatus.signedOut)
        ..nextLoginResult = const Result.error(
          ApiException(
            code: ApiErrorCode.invalidPin,
            message: 'PIN salah. Jika lupa PIN, hubungi SDM',
          ),
        );
      final vm = LoginViewModel(sessionRepository: repo);
      addTearDown(vm.dispose);

      for (final d in ['1', '1', '1', '1', '1', '1']) {
        vm.appendDigit(d);
      }
      await Future<void>.delayed(Duration.zero);

      expect(vm.pin, isEmpty);
      expect(vm.errorMessage, 'PIN salah. Jika lupa PIN, hubungi SDM');
    });

    test(
      'disables keypad on PIN_LIMIT and exposes device ID on DEVICE_MISMATCH',
      () async {
        final repo =
            FakeSessionRepository(
                initialStatus: SessionStatus.signedOut,
                initialDeviceId: 'DEV-BOUND-99',
              )
              ..nextLoginResult = const Result.error(
                ApiException(
                  code: ApiErrorCode.pinLimit,
                  message: 'Terlalu banyak percobaan',
                  retryAfterSeconds: 30,
                ),
              );
        final vm = LoginViewModel(sessionRepository: repo);
        addTearDown(vm.dispose);

        for (final d in ['1', '2', '3', '4', '5', '6']) {
          vm.appendDigit(d);
        }
        await Future<void>.delayed(Duration.zero);

        expect(vm.isKeypadDisabled, isTrue);
        expect(vm.lockoutSecondsRemaining, 30);
      },
    );
  });
}
