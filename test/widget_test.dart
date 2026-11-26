import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pedal_track/auth/auth_repository.dart';
import 'package:pedal_track/main.dart';
import 'package:pedal_track/core/widgets/custom_button.dart';

class TestAuth implements AuthRepository {
  TestAuth({this.account});

  Account? account;
  final changes = StreamController<Account?>.broadcast();
  Completer<void>? signInRequest;
  String? resetEmail;
  int registrations = 0;
  int signIns = 0;

  @override
  Stream<Account?> get accounts async* {
    yield account;
    yield* changes.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    signIns++;
    await signInRequest?.future;
    account = Account(id: 'test', email: email, name: 'Alex');
    changes.add(account);
  }

  @override
  Future<void> signUp(String name, String email, String password) async {
    registrations++;
    account = Account(id: 'test', email: email, name: name);
    changes.add(account);
  }

  @override
  Future<void> resetPassword(String email) async => resetEmail = email;

  @override
  Future<void> updateProfile(String name, String? photoUrl) async {
    account = Account(
      id: account!.id,
      email: account!.email,
      name: name,
      photoUrl: photoUrl,
    );
    changes.add(account);
  }

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {}

  @override
  Future<void> signOut() async {
    account = null;
    changes.add(null);
  }
}

Future<void> tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pump();
}

Future<void> fill(WidgetTester tester, int index, String value) async {
  await tester.enterText(find.byType(TextFormField).at(index), value);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('Journal routes share Provider and update persisted data', (
    tester,
  ) async {
    final auth = TestAuth(
      account: const Account(
        id: 'test',
        email: 'alex@example.com',
        name: 'Alex',
      ),
    );
    addTearDown(auth.changes.close);
    await tester.pumpWidget(MyApp(repository: auth));
    await tester.pumpAndSettle();
    await tap(tester, 'Rides');
    await tester.pumpAndSettle();
    await tap(tester, 'Sep 28, 2026');
    await tester.pumpAndSettle();
    expect(find.text('Ride Details'), findsOneWidget);
    await tap(tester, 'Edit');
    await tester.pumpAndSettle();
    await fill(tester, 1, '60 km');
    final save = find.widgetWithText(CustomButton, 'Update Ride');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('60.0 km'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Registration validates the form before creating an account', (
    tester,
  ) async {
    final auth = TestAuth();
    addTearDown(auth.changes.close);
    await tester.pumpWidget(MyApp(repository: auth));
    await tester.pumpAndSettle();

    await tap(tester, "Don't have an account?");
    await tap(tester, 'Register');
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(auth.registrations, 0);

    await fill(tester, 0, '  Alex  ');
    await fill(tester, 1, 'alex@example.com');
    await fill(tester, 2, 'bike1234');
    await fill(tester, 3, 'different');
    await tap(tester, 'Register');
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(auth.registrations, 0);

    await fill(tester, 3, 'bike1234');
    await tap(tester, 'Register');
    await tester.pumpAndSettle();
    expect(auth.registrations, 1);
    expect(auth.account?.name, 'Alex');
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Login blocks repeat submission and shows a server error', (
    tester,
  ) async {
    final auth = TestAuth()..signInRequest = Completer<void>();
    addTearDown(auth.changes.close);
    await tester.pumpWidget(MyApp(repository: auth));
    await tester.pumpAndSettle();
    await fill(tester, 0, 'alex@example.com');
    await fill(tester, 1, 'bike1234');
    await tap(tester, 'Login');
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);

    auth.signInRequest!.completeError(
      FirebaseAuthException(code: 'invalid-credential'),
    );
    await tester.pumpAndSettle();
    expect(auth.signIns, 1);
    expect(
      find.text('Check your email and password and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('Reset fits a narrow screen and sends the validated email', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    final auth = TestAuth();
    addTearDown(auth.changes.close);
    await tester.pumpWidget(MyApp(repository: auth));
    await tester.pumpAndSettle();
    await tap(tester, 'Forgot password?');
    await tester.pumpAndSettle();
    final dialog = find.byType(Dialog);
    expect(tester.widget<Dialog>(dialog).backgroundColor, Colors.white);
    await tap(tester, 'Send reset link');
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(auth.resetEmail, isNull);

    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextFormField)),
      '  alex@example.com  ',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    await tap(tester, 'Send reset link');
    await tester.pumpAndSettle();
    expect(auth.resetEmail, 'alex@example.com');
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets(
    'A restored session opens the profile and sign out returns to login',
    (tester) async {
      final auth = TestAuth(
        account: const Account(
          id: 'test',
          email: 'alex@example.com',
          name: 'Alex',
        ),
      );
      addTearDown(auth.changes.close);
      await tester.pumpWidget(MyApp(repository: auth));
      await tester.pumpAndSettle();
      await tap(tester, 'Profile');
      expect(find.text('alex@example.com'), findsOneWidget);
      await tap(tester, 'Sign out');
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsOneWidget);
    },
  );
}
