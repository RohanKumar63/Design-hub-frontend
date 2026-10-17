/// How the mock data behaves, for trying every state of a screen by hand:
///
/// ```
/// flutter run --dart-define=MOCK_SCENARIO=slow
/// ```
///
/// - `normal` (default): sample data after a short delay.
/// - `slow`: the same data, but every call takes [slowDelay] (spinners,
///   skeletons, double taps).
/// - `empty`: lists come back empty (empty states).
/// - `error`: data calls fail (error states and Retry).
///
/// Login and sign-up keep working in every scenario, so the screens behind
/// them can still be reached. Has no effect once the real API is used.
enum MockScenario {
  normal,
  slow,
  empty,
  error;

  static const _fromBuild = String.fromEnvironment('MOCK_SCENARIO');

  /// The scenario this build runs with. Tests may set it; reset it after.
  static MockScenario current = parse(_fromBuild);

  /// How long each mock call takes in the `slow` scenario.
  static const slowDelay = Duration(seconds: 3);

  /// Unknown or missing names mean [normal].
  static MockScenario parse(String? name) {
    final wanted = name?.trim().toLowerCase();
    for (final s in values) {
      if (s.name == wanted) return s;
    }
    return normal;
  }
}
