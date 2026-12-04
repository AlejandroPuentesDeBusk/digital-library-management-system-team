import 'package:material_ui/material_ui.dart';

/// Short confirmation or error message at the bottom of the screen.
void showFeedback(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final colors = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? colors.error : null,
      ),
    );
}
