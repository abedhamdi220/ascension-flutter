enum RequestStatusEnum {
  initial,
  loading,
  success,
  empty,
  failure;

  bool get isLoading => this == initial || this == loading;
  bool get isFailure => this == failure;
  bool get isEmpty => this == empty;
  bool get isSuccess => this == success;
}
