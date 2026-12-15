import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/app_failure.dart';

void main() {
  test('F1 user failures never expose exception text or private paths', () {
    for (final error in [
      StateError('secret-token-123'),
      const FileSystemException('private', 'C:/private/file'),
      const HandshakeException('secret-token-123'),
      const FormatException('secret-token-123'),
    ]) {
      final failure = AppFailure.from(error);
      expect(failure.message, isNot(contains('secret-token-123')));
      expect(failure.message, isNot(contains('C:/private')));
      expect(failure.code, isNotEmpty);
    }
  });
}
