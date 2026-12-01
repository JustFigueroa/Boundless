import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'src/app_scope.dart';
import 'src/screens/shell.dart';
import 'src/services/repository.dart';
import 'src/services/settings.dart';
import 'src/services/actions.dart';
import 'src/services/guidance_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final settings = Settings(preferences);
  const connected = bool.fromEnvironment('USE_FIREBASE');
  const localLlm = bool.fromEnvironment('USE_LOCAL_LLM');
  try {
    ChurchRepository repository;
    if (connected) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firestore.FirebaseFirestore.instance.settings = const firestore.Settings(
        persistenceEnabled: false,
      );
      repository = FirebaseRepository(
        firestore.FirebaseFirestore.instance,
        FirebaseAuth.instance,
      );
    } else {
      repository = DemoRepository(preferences);
    }
    runApp(BoundlessConnectApp(
      repository: repository,
      settings: settings,
      guidanceRepository: connected
          ? FirebaseGuidanceRepository()
          : localLlm
              ? LocalLlmGuidanceRepository(endpoint: const String.fromEnvironment('LOCAL_LLM_URL', defaultValue: 'http://127.0.0.1:11434/api/generate'), model: const String.fromEnvironment('LOCAL_LLM_MODEL', defaultValue: 'qwen2.5:3b'))
              : const DemoGuidanceRepository(),
    ));
  } catch (_) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 56),
                  const SizedBox(height: 20),
                  const Text(
                    'Firebase setup could not be loaded.\nNo form data was sent.\n\nNo se pudo cargar Firebase. No se enviaron datos.',
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => runApp(
                      BoundlessConnectApp(
                        repository: DemoRepository(preferences),
                        settings: settings,
                        guidanceRepository: const DemoGuidanceRepository(),
                      ),
                    ),
                    child: const Text('Open device demo / Abrir demostración'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BoundlessConnectApp extends StatelessWidget {
  const BoundlessConnectApp({
    super.key,
    required this.repository,
    required this.settings,
    this.actions,
    this.guidanceRepository,
  });
  final ChurchRepository repository;
  final Settings settings;
  final ChurchActions? actions;
  final GuidanceRepository? guidanceRepository;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => AppScope(
      repository: repository,
      settings: settings,
      actions: actions ?? DeviceActions(),
      guidanceRepository: guidanceRepository ?? const DemoGuidanceRepository(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Boundless Connect',
        locale: Locale(settings.language),
        supportedLocales: const [Locale('en'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Poppins',
          scaffoldBackgroundColor: const Color(0xFFF9F4EF),
          textTheme: const TextTheme(
            headlineMedium: TextStyle(
              fontFamily: 'Unbounded',
              fontSize: 26,
              height: 1.3,
            ),
          ),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0E6A87),
            primary: const Color(0xFF0E6A87),
            secondary: const Color(0xFFFBB22F),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF9F4EF),
            foregroundColor: Color(0xFF081817),
            centerTitle: false,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
          cardTheme: const CardThemeData(
            color: Colors.white,
            elevation: 0,
            margin: EdgeInsets.symmetric(vertical: 7),
          ),
        ),
        home: const Shell(),
      ),
    ),
  );
}
