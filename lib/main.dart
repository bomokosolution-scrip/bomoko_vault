import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'state.dart';
import 'ui/backdrop.dart';
import 'ui/gate.dart';
import 'ui/splash.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Options passées explicitement : pas besoin du plugin Gradle "google-services".
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    // L'application reste utilisable hors-ligne (coffre, générateur) même si
    // Firebase est injoignable ; seules les fonctions en ligne seront indisponibles.
    debugPrint('Firebase init failed: $e');
  }
  runApp(const BomokoApp());
}

class BomokoApp extends StatefulWidget {
  const BomokoApp({super.key});

  @override
  State<BomokoApp> createState() => _BomokoAppState();
}

class _BomokoAppState extends State<BomokoApp> {
  final _state = AppState();

  @override
  Widget build(BuildContext context) {
    return AppScope(state: _state, child: const _AppView());
  }
}

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF7043), brightness: b),
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle:
          dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark
          ? Colors.black.withValues(alpha: .45)
          : Colors.white.withValues(alpha: .65),
      indicatorColor: const Color(0xFFFF7043).withValues(alpha: .35),
    ),
    drawerTheme: DrawerThemeData(
        backgroundColor:
            dark ? const Color(0xFF181220) : const Color(0xFFFFF4EC)),
    snackBarTheme: SnackBarThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
  );
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  bool _ready = false;
  bool _started = false;

  Future<void> _boot(AppState s) async {
    await Future.wait([
      s.load().then((_) => s.initOnline()),
      Future.delayed(const Duration(milliseconds: 2400)),
    ]);
    s.refresh();
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!_started) {
      _started = true;
      _boot(s);
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bomoko Vault',
      themeMode: s.mode,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      builder: (context, child) => Backdrop(child: child!),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 700),
        child: _ready
            ? const Gate(key: ValueKey('gate'))
            : const Splash(key: ValueKey('splash')),
      ),
    );
  }
}
