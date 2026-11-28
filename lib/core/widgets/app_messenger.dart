import 'package:flutter/material.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void showAppSnackBar(
  String message, {
  Duration duration = const Duration(seconds: 4),
  bool isError = false,
}) {
  final state = rootScaffoldMessengerKey.currentState;
  if (state == null) return;
  state.clearSnackBars();
  state.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: duration,
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? Colors.red.shade800 : null,
    ),
  );
}
