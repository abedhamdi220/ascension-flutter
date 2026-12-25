import 'dart:math';

import 'package:life_game/core/clock.dart';

class IdGenerator {
  IdGenerator({Clock clock = const SystemClock(), Random? random})
    : _clock = clock,
      _random = random ?? Random.secure();

  final Clock _clock;
  final Random _random;

  static const _alphabet = '0123456789abcdefghijklmnopqrstuvwxyz';

  String next() {
    final time = _clock.now().toUtc().microsecondsSinceEpoch.toRadixString(36);
    final suffix = List.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    return '$time$suffix';
  }
}
