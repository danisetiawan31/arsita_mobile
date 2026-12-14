import 'dart:async';

import 'package:arsita_mobile/utils/command.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Command0', () {
    test('completes with Ok result and notifies listeners', () async {
      final completer = Completer<Result<String>>();
      final command = Command0<String>(() => completer.future);
      var notifications = 0;
      command.addListener(() => notifications++);

      expect(command.running, isFalse);
      expect(command.completed, isFalse);
      expect(command.error, isFalse);
      expect(command.result, isNull);

      final future = command.execute();
      expect(command.running, isTrue);
      expect(notifications, 1);

      completer.complete(const Result.ok('berhasil'));
      await future;

      expect(command.running, isFalse);
      expect(command.completed, isTrue);
      expect(command.error, isFalse);
      expect((command.result as Ok<String>).value, 'berhasil');
      expect(notifications, 2);
    });

    test('completes with Error result', () async {
      final exception = Exception('gagal');
      final command = Command0<void>(() async => Result.error(exception));

      await command.execute();

      expect(command.running, isFalse);
      expect(command.completed, isFalse);
      expect(command.error, isTrue);
      expect((command.result as Error).error, exception);
    });

    test('prevents concurrent execution while running', () async {
      var callCount = 0;
      final completer = Completer<Result<void>>();
      final command = Command0<void>(() {
        callCount++;
        return completer.future;
      });

      final first = command.execute();
      final second = command.execute();

      expect(callCount, 1);
      completer.complete(const Result.ok(null));
      await Future.wait([first, second]);

      expect(callCount, 1);
      expect(command.running, isFalse);
    });

    test('resets running to false when action throws', () async {
      final command = Command0<void>(() async {
        throw StateError('unexpected');
      });

      await expectLater(command.execute(), throwsStateError);
      expect(command.running, isFalse);
      expect(command.result, isNull);
    });

    test('clearResult clears previous state and notifies listeners', () async {
      final command = Command0<int>(() async => const Result.ok(1));
      await command.execute();
      expect(command.completed, isTrue);

      var notified = false;
      command.addListener(() => notified = true);
      command.clearResult();

      expect(command.result, isNull);
      expect(command.completed, isFalse);
      expect(command.error, isFalse);
      expect(notified, isTrue);
    });
  });

  group('Command1', () {
    test('passes argument to action and stores result', () async {
      final command = Command1<int, String>((input) async {
        return Result.ok(input.length);
      });

      await command.execute('ARSITA');

      expect(command.completed, isTrue);
      expect((command.result as Ok<int>).value, 6);
    });
  });
}
