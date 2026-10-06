/// Simulated network latency for mock repositories (PRD: 300–800 ms).
Future<void> fakeDelay([int milliseconds = 500]) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));
