import 'mock_scenario.dart';

/// Simulated network latency for mock repositories (PRD: 300–800 ms).
/// In the `slow` [MockScenario] every call takes [MockScenario.slowDelay].
Future<void> fakeDelay([int milliseconds = 500]) => Future<void>.delayed(
  MockScenario.current == MockScenario.slow
      ? MockScenario.slowDelay
      : Duration(milliseconds: milliseconds),
);
