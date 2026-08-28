import 'package:flutter/material.dart';

/// The one way user feedback is surfaced — same bottom snackbar pattern the
/// existing screens use (hide current, then show), so messages never stack.
void showAppSnackBar(BuildContext context, String message, {Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
}
