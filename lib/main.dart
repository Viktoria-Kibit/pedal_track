import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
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
import 'data/firestore_journal_repository.dart';
import 'data/photo_repository.dart';

import 'auth/auth_repository.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError('This app is configured for Android.');
    }
    await Firebase.initializeApp();
    final crashlytics = FirebaseCrashlytics.instance;
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(crashlytics.recordError(error, stack, fatal: true));
      return true;
    };

    final analytics = FirebaseAnalytics.instance;
    const storageUrl = String.fromEnvironment(
      'PEDALTRACK_PHOTO_ENDPOINT',
      defaultValue:
          'https://iwyotadgkcjqjcfdfpud.supabase.co/functions/v1/upload-photo',
    );
    final photoEndpoint = Uri.tryParse(storageUrl);
    runApp(
      MyApp(
        repository: FirebaseAuthRepository(FirebaseAuth.instance),
        createJournal: (account) => JournalModel.cloud(
          FirestoreJournalRepository(FirebaseFirestore.instance, account.id),
          photoEndpoint != null && photoEndpoint.scheme == 'https'
              ? PhotoRepository(
                  FirebaseAuth.instance,
                  account.id,
                  photoEndpoint,
                )
              : null,
          account,
        ),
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
    this.createJournal,
    this.analytics,
    this.sendTestError,
  });
  final AuthRepository repository;
  final JournalModel Function(Account)? createJournal;
  final FirebaseAnalytics? analytics;
  final Future<void> Function()? sendTestError;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthModel(repository),
      child: Consumer<AuthModel>(
        builder: (context, auth, _) => ChangeNotifierProvider(
          key: ValueKey(auth.account?.id),
          create: (_) {
            final account = auth.account;
            if (account != null && createJournal != null) {
              return createJournal!(account)..load();
            }
            return JournalModel(JournalStorage(account?.id ?? 'guest'))..load();
          },
          child: MaterialApp(
            title: 'PedalTrack',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFFFF6B00),
                onPrimary: Colors.white,
                primaryContainer: Color(0xFFFFEECC),
                onPrimaryContainer: Color(0xFFFF6B00),
                secondary: Color(0xFFFF6B00),
                onSecondary: Colors.white,
                surface: Colors.white,
                onSurface: Color(0xFF1E1E1E),
                onSurfaceVariant: Color(0xFF757575),
                surfaceContainerLowest: Colors.white,
                surfaceContainerLow: Colors.white,
                surfaceContainer: Colors.white,
                surfaceContainerHigh: Colors.white,
                surfaceContainerHighest: Color(0xFFF8F9FA),
                outline: Color(0xFFE0E0E0),
                outlineVariant: Color(0xFFF1F1F1),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white,
                foregroundColor: Color(0xFF1E1E1E),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                titleTextStyle: TextStyle(
                  color: Color(0xFF1E1E1E),
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              cardTheme: CardThemeData(
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFF1F1F1)),
                ),
              ),
              bottomNavigationBarTheme: const BottomNavigationBarThemeData(
                backgroundColor: Colors.white,
              ),
              dialogTheme: const DialogThemeData(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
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
