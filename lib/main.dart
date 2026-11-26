import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/auth_model.dart';
import 'state/journal_model.dart';
import 'data/journal_storage.dart';

import 'auth/auth_repository.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError('This lab is configured for Android.');
    }
    await Firebase.initializeApp();
    final crashlytics = FirebaseCrashlytics.instance;
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(crashlytics.recordError(error, stack, fatal: true));
      return true;
    };

    final analytics = FirebaseAnalytics.instance;
    runApp(
      MyApp(
        repository: FirebaseAuthRepository(FirebaseAuth.instance),
        analytics: analytics,
        sendTestError: kDebugMode
            ? () => crashlytics.recordError(
                StateError('PedalTrack Lab 4 test exception'),
                StackTrace.current,
                reason: 'Manual laboratory verification',
              )
            : null,
      ),
    );
  } catch (error, stack) {
    debugPrint('Firebase initialization failed: $error\n$stack');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Firebase setup failed. Check the Android app configuration.',
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.repository,
    this.analytics,
    this.sendTestError,
  });
  final AuthRepository repository;
  final FirebaseAnalytics? analytics;
  final Future<void> Function()? sendTestError;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthModel(repository),
      child: Consumer<AuthModel>(
        builder: (context, auth, _) => ChangeNotifierProvider(
          key: ValueKey(auth.account?.id),
          create: (_) =>
              JournalModel(JournalStorage(auth.account?.id ?? 'guest'))..load(),
          child: MaterialApp(
            title: 'PedalTrack',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFFFF6B00),
              ),
              useMaterial3: true,
            ),
            home: _AuthGate(
              repository: repository,
              analytics: analytics,
              sendTestError: sendTestError,
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({
    required this.repository,
    this.analytics,
    this.sendTestError,
  });
  final AuthRepository repository;
  final FirebaseAnalytics? analytics;
  final Future<void> Function()? sendTestError;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _submitting = false;

  void _log(Future<void> Function(FirebaseAnalytics analytics) event) {
    final analytics = widget.analytics;
    if (analytics != null) {
      unawaited(
        Future<void>.sync(() => event(analytics)).catchError(
          (Object error) =>
              debugPrint('Analytics could not log an event: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthModel>(
      builder: (context, auth, _) {
        if (auth.sessionError != null) {
          return const Scaffold(
            body: Center(
              child: Text('Could not restore your session. Reopen the app.'),
            ),
          );
        }
        if (auth.loading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final account = auth.account;
        if (account == null || _submitting) {
          return LoginScreen(
            repository: auth,
            onBusyChanged: (busy) => setState(() => _submitting = busy),
            onAuth: (registered) => _log(
              (analytics) => registered
                  ? analytics.logSignUp(signUpMethod: 'email')
                  : analytics.logLogin(loginMethod: 'email'),
            ),
          );
        }
        return MainScreen(
          key: ValueKey(account.id),
          repository: auth,
          account: account,
          onScreen: (screen) =>
              _log((analytics) => analytics.logScreenView(screenName: screen)),
          sendTestError: widget.sendTestError,
        );
      },
    );
  }
}
