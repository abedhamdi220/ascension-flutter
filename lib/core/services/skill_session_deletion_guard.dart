
abstract interface class SkillSessionDeletionGuard {
  Future<T> runWithNoActiveSessionFor<T>(
    Set<String> skillIds,
    Future<T> Function() operation,
  );
}
