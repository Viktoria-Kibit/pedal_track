import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pedal_track/main.dart';

void main() {
  testWidgets('Password reset validates email and confirms the demo request', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    final forgotPassword = find.text('Forgot password?');
    await tester.ensureVisible(forgotPassword);
    await tester.tap(forgotPassword);
    await tester.pumpAndSettle();

    final send = find.text('Send reset link');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(field, ' alex@example.com ');
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(
      find.text('Demo: password reset request confirmed.'),
      findsOneWidget,
    );
  });

  testWidgets('Password reset can be cancelled', (tester) async {
    await tester.pumpWidget(const MyApp());

    final forgotPassword = find.text('Forgot password?');
    await tester.ensureVisible(forgotPassword);
    await tester.tap(forgotPassword);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(forgotPassword, findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Password reset fits a narrow phone with the keyboard open', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(const MyApp());

    final forgotPassword = find.text('Forgot password?');
    await tester.ensureVisible(forgotPassword);
    await tester.tap(forgotPassword);
    await tester.pumpAndSettle();

    final dialog = find.byType(Dialog);
    final form = find.descendant(of: dialog, matching: find.byType(Form));
    final surface = tester.widget<Dialog>(dialog);
    expect(surface.backgroundColor, Colors.white);
    expect(tester.getSize(form).width, 224);

    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    final send = find.text('Send reset link');
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    expect(send.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
