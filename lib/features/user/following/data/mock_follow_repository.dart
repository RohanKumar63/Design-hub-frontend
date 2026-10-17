import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/follow_repository.dart';

/// Keeps the followed ids in memory (until the app restarts), starting from
/// [MockBackend.initialFollowing]. [simulateError] makes every call fail.
class MockFollowRepository implements FollowRepository {
  MockFollowRepository({this.simulateError = false});

  final bool simulateError;

  final Set<String> _following = {...MockBackend.initialFollowing};

  @override
  Future<Set<String>> loadFollowing() async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    return {..._following};
  }

  @override
  Future<void> setFollowing(String designerId, {required bool follow}) async {
    await fakeDelay(250);
    if (simulateError) throw Exception('Mock error');
    follow ? _following.add(designerId) : _following.remove(designerId);
  }
}
