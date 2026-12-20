abstract final class AgeCalculator {
  static int ageOn(DateTime birthDate, DateTime onDate) {
    final birth = DateTime(birthDate.year, birthDate.month, birthDate.day);
    final today = DateTime(onDate.year, onDate.month, onDate.day);
    if (birth.isAfter(today)) {
      throw ArgumentError.value(
        birthDate,
        'birthDate',
        'must not be in the future',
      );
    }

    var years = today.year - birth.year;
    final birthdayHasPassed =
        today.month > birth.month ||
        (today.month == birth.month && today.day >= birth.day);
    if (!birthdayHasPassed) years--;
    return years;
  }

  static String toDayKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime fromDayKey(String value) {
    final parts = value.split('-');
    if (parts.length != 3) throw FormatException('Invalid birthDay', value);
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    if (toDayKey(date) != value) {
      throw FormatException('Invalid birthDay', value);
    }
    return date;
  }


  static DateTime? tryFromDayKey(String value) {
    try {
      return fromDayKey(value);
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  static int? tryAgeOn(DateTime birthDate, DateTime onDate) {
    try {
      return ageOn(birthDate, onDate);
    } on ArgumentError {
      return null;
    }
  }
}
