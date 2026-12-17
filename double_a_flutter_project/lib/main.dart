import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart' hide Text;

import 'auth_screens.dart';
import 'catalog.dart';
import 'core.dart';
import 'extras.dart';
import 'extras2.dart';
import 'shop_screens.dart';
import 'sync.dart';
import 'update.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyD6Pb8ISbZLOSxajsgBOM-dg5GVjE-wKLI',
  appId: '1:751205429812:android:9a677486be7d97ab0f9061',
  messagingSenderId: '751205429812',
  projectId: 'double-a-store-3a2b6',
  storageBucket: 'double-a-store-3a2b6.firebasestorage.app',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  await Prefs.init();
  settings.load();
  ErrorLog.init();
  FirebaseAuth.instance.authStateChanges().listen((u) {
    if (u != null) {
      CloudSync.start(u.uid);
    } else {
      CloudSync.stop();
    }
  });
  await Catalog.init();
  runApp(const DoubleAApp());
}

class DoubleAApp extends StatelessWidget {
  const DoubleAApp({super.key});

  ThemeData _theme(bool dark) {
    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF111113) : Colors.white,
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold,
        primary: gold,
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      fontFamily: settings.ar ? 'Tajawal' : 'Poppins',
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? ink : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? gold
                : (dark ? const Color(0xFF48484A) : const Color(0xFFBDBDBD))),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? const Color(0xFF1E1E20) : Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF3A3A3C) : ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        actionTextColor: gold,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SmoothTransitions(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Changing language or dark mode rebuilds the whole app (new key), so
    // every screen picks up the new colours and texts.
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => KeyedSubtree(
        key: ValueKey('${settings.dark}-${settings.ar}'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Double A',
          theme: _theme(settings.dark),
          builder: (context, child) {
            // Keep layouts intact when the phone uses very large system fonts.
            return Directionality(
              textDirection:
                  settings.ar ? TextDirection.rtl : TextDirection.ltr,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15),
                ),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: SplashGate(
            child: Prefs.get('pref:onboarded') == '1'
                ? const AuthGate()
                : const OnboardingScreen(next: AuthGate()),
          ),
        ),
      ),
    );
  }
}

/// Shows the shop for a signed-in, verified user; otherwise the login flow.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user != null && user.emailVerified) {
          return const UpdateGate(child: HomeScreen());
        }
        return const AuthFlow();
      },
    );
  }
}
