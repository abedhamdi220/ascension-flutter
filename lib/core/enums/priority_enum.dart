
enum PriorityEnum {
  low,
  medium,
  high;

  int get sortRank => switch (this) {
    PriorityEnum.low => 0,
    PriorityEnum.medium => 1,
    PriorityEnum.high => 2,
  };

  String get label => switch (this) {
    PriorityEnum.low => 'Low',
    PriorityEnum.medium => 'Medium',
    PriorityEnum.high => 'High',
  };

  static PriorityEnum fromKey(String key) => PriorityEnum.values.firstWhere(
    (value) => value.name == key,
    orElse: () => throw FormatException('Unknown goal priority: $key'),
  );
}
