import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/availability_repository.dart';
import '../domain/booking_request.dart';

/// One-hour slots inside each designer's own opening hours (from
/// [MockBackend]), skipping 1–2 PM; no slots when the store is closed.
/// Toggle [simulateError] / [simulateEmpty] to see those states.
class MockAvailabilityRepository implements AvailabilityRepository {
  const MockAvailabilityRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  @override
  Future<List<AppointmentSlot>> loadSlots(
    String designerId,
    DateTime date,
  ) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const [];
    final d = MockBackend.designer(designerId);
    final open = d?.opensHour;
    final close = d?.closesHour;
    if (open == null || close == null) return const [];
    return [
      for (var h = open; h < close; h++)
        if (h != 13)
          AppointmentSlot(
            start: Duration(hours: h),
            end: Duration(hours: h + 1),
          ),
    ];
  }
}
