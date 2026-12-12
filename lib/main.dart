import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'state.dart';
import 'ui/backdrop.dart';
import 'ui/gate.dart';
import 'ui/splash.dart';

/// Si quelque chose casse avant ou après le premier écran, le message
/// apparaît ici au lieu de fermer l'application sans explication.
final ValueNotifier<String?> lastError = ValueNotifier(null);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    lastError.value = '${details.exceptionAsString()}\n\n${details.stack}';
  };

  runZonedGuarded(() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    } catch (e, st) {
      lastError.value = 'Firebase init: $e\n\n$st';
    }
    runApp(const BomokoApp());
  }, (error, stack) {
    lastError.value = '$error\n\n$stack';
  });
}

class BomokoApp extends StatefulWidget {
  const BomokoApp({super.key});

  @override
  State<BomokoApp> createState() => _BomokoAppState();
}

class _BomokoAppState extends State<BomokoApp> {
  AppState? _state;
  String? _ctorError;

  @override
  void initState() {
    super.initState();
    try {
      _state = AppState();
    } catch (e, st) {
      _ctorError = '$e\n\n$st';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ctorError != null) return _ErrorApp(_ctorError!);
    return ValueListenableBuilder<String?>(
      valueListenable: lastError,
      builder: (context, err, child) {
        if (err != null) return _ErrorApp(err);
        return child!;
      },
      child: AppScope(state: _state!, child: const _AppView()),
    );
  }
}

class _ErrorApp extends StatelessWidget {
  final String message;
  const _ErrorApp(this.message);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        backgroundColor: const Color(0xFF1A0000),
        appBar: AppBar(
            backgroundColor: Colors.red.shade900,
            title: const Text('Erreur — envoyez cet écran à Bomoko Solution')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(message,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copier'),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: message)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Continuer quand même'),
                    onPressed: () => lastError.value = null,
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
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
    try {
      await Future.wait([
        s.load().then((_) => s.initOnline()),
        Future.delayed(const Duration(milliseconds: 2400)),
      ]);
      s.refresh();
    } catch (e, st) {
      lastError.value = 'Boot: $e\n\n$st';
      return;
    }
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
