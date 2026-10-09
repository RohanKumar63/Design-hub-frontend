import '../../../../core/mock/fake_delay.dart';
import '../domain/availability_repository.dart';
import '../domain/booking_request.dart';

/// Same five slots every day. Toggle [simulateError] / [simulateEmpty] to see
/// the error and empty states.
class MockAvailabilityRepository implements AvailabilityRepository {
  const MockAvailabilityRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _slots = [
    AppointmentSlot(
      start: Duration(hours: 10),
      end: Duration(hours: 11, minutes: 30),
    ),
    AppointmentSlot(start: Duration(hours: 12), end: Duration(hours: 13)),
    AppointmentSlot(
      start: Duration(hours: 14),
      end: Duration(hours: 14, minutes: 45),
    ),
    AppointmentSlot(
      start: Duration(hours: 15),
      end: Duration(hours: 16, minutes: 30),
    ),
    AppointmentSlot(start: Duration(hours: 17), end: Duration(hours: 19)),
  ];

  @override
  Future<List<AppointmentSlot>> loadSlots(
    String designerId,
    DateTime date,
  ) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    return simulateEmpty ? const [] : _slots;
  }
}
