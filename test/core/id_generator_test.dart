import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/id_generator.dart';

void main() {
  test('generates non-empty IDs with a stable timestamp prefix and suffix', () {
    final instant = DateTime.utc(2026, 12, 23, 10);
    final generator = IdGenerator(
      clock: _FixedClock(instant),
      random: Random(7),
    );

    final id = generator.next();
    final timestampPrefix = instant.microsecondsSinceEpoch.toRadixString(36);

    expect(id, startsWith(timestampPrefix));
    expect(
      id.substring(timestampPrefix.length),
      matches(RegExp(r'^[0-9a-z]{6}$')),
    );
  });

  test(
    'sequential IDs remain distinct when generated in the same microsecond',
    () {
      final generator = IdGenerator(
        clock: _FixedClock(DateTime.utc(2026, 12, 23)),
        random: Random(1234),
      );
      final ids = List.generate(100, (_) => generator.next());

      expect(ids.toSet(), hasLength(ids.length));
    },
  );
}

class _FixedClock implements Clock {
  const _FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}
