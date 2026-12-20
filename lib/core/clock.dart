
abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

class ManualClock implements Clock {
  ManualClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void set(DateTime value) => _now = value;

  void advance(Duration by) => _now = _now.add(by);
}

class GuardedClock implements Clock {
  GuardedClock(this._base, {this._lastKnownAt});

  final Clock _base;
  DateTime? _lastKnownAt;

  DateTime? get lastKnownAt => _lastKnownAt;

  @override
  DateTime now() {
    final real = _base.now();
    final last = _lastKnownAt;
    return (last != null && real.isBefore(last)) ? last : real;
  }

  DateTime stamp() {
    final value = now();
    _lastKnownAt = value;
    return value;
  }

  void restore(DateTime lastKnownAt) {
    final current = _lastKnownAt;
    if (current == null || lastKnownAt.isAfter(current)) {
      _lastKnownAt = lastKnownAt;
    }
  }
}

abstract final class DayKey {
  static String of(DateTime time) {
    final t = time.toLocal();
    final m = t.month.toString().padLeft(2, '0');
    final d = t.day.toString().padLeft(2, '0');
    return '${t.year.toString().padLeft(4, '0')}-$m-$d';
  }

  static DateTime parse(String key) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) {
      throw FormatException('Invalid dayKey', key);
    }
    final parts = key.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      throw FormatException('Invalid dayKey', key);
    }
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Invalid dayKey', key);
    }
    return parsed;
  }


  static String shift(String key, int days) {
    final base = parse(key);
    return of(DateTime(base.year, base.month, base.day + days));
  }

  static int daysBetween(String from, String to) {
    final a = parse(from);
    final b = parse(to);
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }
}
