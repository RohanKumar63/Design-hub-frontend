import 'package:flutter/widgets.dart';

import 'confirm_dialog.dart';

/// "Discard changes?" before leaving a form with unsaved edits.
Future<bool> confirmDiscard(BuildContext context) => showConfirmDialog(
  context,
  title: 'Discard changes?',
  message: 'Your changes will not be saved.',
  confirmLabel: 'Discard',
  cancelLabel: 'Keep editing',
  destructive: true,
);

/// Asks [confirmDiscard] when the system back button / gesture would leave
/// a form while [isDirty] says it has unsaved edits; [onLeave] does the
/// actual navigation. Use the same check for the page's own Back button
/// (see [leaveForm]).
class DiscardGuard extends StatelessWidget {
  const DiscardGuard({
    super.key,
    required this.isDirty,
    required this.onLeave,
    required this.child,
  });

  final bool Function() isDirty;
  final VoidCallback onLeave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leaveForm(context, isDirty: isDirty(), onLeave: onLeave);
      },
      child: child,
    );
  }
}

/// Leaves a form: straight away when nothing changed, otherwise after the
/// user confirms discarding.
Future<void> leaveForm(
  BuildContext context, {
  required bool isDirty,
  required VoidCallback onLeave,
}) async {
  if (isDirty && !await confirmDiscard(context)) return;
  if (context.mounted) onLeave();
}
