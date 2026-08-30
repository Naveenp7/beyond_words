import 'package:beyond_words/core/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result tests', () {
    test('Success should wrap data correctly', () {
      const result = Result.success('test_data');

      expect(result.isSuccess, true);
      expect(result.isFailure, false);
      expect(result.getOrNull(), 'test_data');
      expect(result.getOrElse('default'), 'test_data');

      result.when(
        success: (data) => expect(data, 'test_data'),
        failure: (_, __) => fail('Should not enter failure'),
      );
    });

    test('Failure should wrap message and error correctly', () {
      final exception = Exception('test_exception');
      final result = Result<String>.failure('error_msg', exception: exception);

      expect(result.isSuccess, false);
      expect(result.isFailure, true);
      expect(result.getOrNull(), null);
      expect(result.getOrElse('default'), 'default');

      result.when(
        success: (_) => fail('Should not enter success'),
        failure: (msg, exc) {
          expect(msg, 'error_msg');
          expect(exc, exception);
        },
      );
    });

    test('map should transform success state', () {
      const result = Result.success(5);
      final mapped = result.map((val) => val * 2);

      expect(mapped.getOrNull(), 10);
    });

    test('map should bypass failure state', () {
      const result = Result<int>.failure('error');
      final mapped = result.map((val) => val * 2);

      expect(mapped.isFailure, true);
      expect(mapped.getOrNull(), null);
    });
  });
}
