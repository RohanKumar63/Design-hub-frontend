import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/session/session.dart';

/// Signs in the test account that may open [location]: the designer for
/// `/designer/...` pages, the customer for everything else. Pages are behind
/// login (see `auth_guard.dart`), so route tests start signed in like a
/// real tester using the mock logins.
void signInFor(String location) {
  Session.signIn(
    location.startsWith('/designer')
        ? MockAccounts.designer.user
        : MockAccounts.user.user,
  );
}
