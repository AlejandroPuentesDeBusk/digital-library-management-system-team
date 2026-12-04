import 'package:digital_library/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('starts on the sign-in screen', (tester) async {
    await tester.pumpWidget(const DigitalLibraryApp());

    expect(find.text('Digital Library'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('switches to the registration form', (tester) async {
    await tester.pumpWidget(const DigitalLibraryApp());

    await tester.tap(find.text('Create a student account'));
    await tester.pump();

    expect(find.widgetWithText(TextFormField, 'Full name'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
  });

  testWidgets('validates the form before calling the API', (tester) async {
    await tester.pumpWidget(const DigitalLibraryApp());

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });
}
