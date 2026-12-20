/// Guarantees that the post-recovery continuation callback is committed only
/// after it completes successfully. A failed callback can therefore be retried.
class RecoveryReadyGate {
  bool _completed = false;

  bool get isCompleted => _completed;

  Future<void> notify(Future<void> Function()? callback) async {
    if (_completed) return;
    await callback?.call();
    _completed = true;
  }
}
