import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/mock/mock_accounts.dart';
import 'package:flaunze/core/media/media_picker.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/features/user/account/data/mock_user_account_repository.dart';
import 'package:flaunze/features/user/account/domain/user_account.dart';
import 'package:flaunze/features/user/account/presentation/screens/user_edit_profile_screen.dart';

/// Like the live server: a save without interests is refused.
class _NeedsInterests extends MockUserAccountRepository {
  _NeedsInterests();

  int saves = 0;

  @override
  Future<UserDetails> saveDetails(
    UserDetails details, {
    PickedImage? newAvatar,
  }) async {
    if (details.interests.isEmpty) {
      throw const AccountException(interestsNeededMessage);
    }
    saves++;
    return super.saveDetails(details, newAvatar: newAvatar);
  }
}

void main() {
  setUp(() {
    MockUserAccountRepository.reset();
    Session.signIn(MockAccounts.user.user);
  });
  tearDown(Session.signOut);

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  }

  testWidgets('save without interests: the sheet asks, Save saves', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _NeedsInterests();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: UserEditProfileScreen(repository: repo)),
      ),
    );
    await settle(tester);

    final save = find.text('Save Changes');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await settle(tester);

    // The message is in the sheet, not a toast over its button.
    expect(find.text('Pick at least one to save your profile.'), findsOne);
    expect(find.text(interestsNeededMessage), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    // Save stays off until one is picked.
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(repo.saves, 0);

    // Unselected chips must have dark readable text (not white on white).
    final unselectedLabel = tester.widget<Text>(find.text('Bridal Wear'));
    expect(unselectedLabel.style?.color, isNot(Colors.white));

    await tester.tap(find.text('Bridal Wear'));
    await tester.pump();
    // The picked chip is readable: white text on the green.
    final label = tester.widget<Text>(find.text('Bridal Wear'));
    final style = DefaultTextStyle.of(tester.element(find.text('Bridal Wear')))
        .style
        .merge(label.style);
    expect(style.color, isNot(Theme.of(tester.element(save)).primaryColor));

    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(repo.saves, 1);
  });
}
