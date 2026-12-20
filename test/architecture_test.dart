import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/check_architecture.dart' as architecture;

void main() {
  test('lib follows the shared architecture rules', () {
    expect(architecture.check(Directory('lib')), isEmpty);
  });
}
