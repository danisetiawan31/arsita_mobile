import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('ok wraps value and matches Ok', () {
      const result = Result.ok(42);

      expect(result, isA<Ok<int>>());
      switch (result) {
        case Ok(:final value):
          expect(value, 42);
        case Error():
          fail('Expected Ok');
      }
      expect(result.toString(), 'Result<int>.ok(42)');
    });

    test('error wraps exception and matches Error', () {
      final exception = Exception('boom');
      final result = Result<int>.error(exception);

      expect(result, isA<Error<int>>());
      switch (result) {
        case Ok():
          fail('Expected Error');
        case Error(:final error):
          expect(error, exception);
      }
      expect(result.toString(), 'Result<int>.error($exception)');
    });
  });
}
