import 'package:life_game/core/clock.dart';

extension DateTimeDayKeyExtension on DateTime {
  String get dayKey => DayKey.of(this);

  bool isSameLocalDay(DateTime other) => dayKey == other.dayKey;
}
