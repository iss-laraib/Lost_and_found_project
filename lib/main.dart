import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'extras.dart';
import 'firebase_options.dart';
import 'screens/shell.dart';
import 'services/app_controller.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  Object? setupError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    // OFFLINE CACHE: Firestore keeps a local copy and syncs later.
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
  } catch (e) {
    setupError = e;
  }
  runApp(setupError == null ? const CampusFindApp() : SetupErrorApp(error: setupError));
}

class CampusFindApp extends StatefulWidget {
  const CampusFindApp({super.key});

  @override
  State<CampusFindApp> createState() => _CampusFindAppState();
}

class _CampusFindAppState extends State<CampusFindApp> {
  final AppController controller = AppController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          title: 'CampusFind – University Lost & Found',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: controller.themeMode,
          home: const Splash(child: AppShell()),
        ),
      ),
    );
  }
}

/// Shown when Firebase has not been configured yet (firebase_options.dart).
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.local_fire_department_rounded, size: 40, color: Colors.orange),
                    const SizedBox(height: 12),
                    Text('Firebase is not configured yet',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    const Text('Run these commands in the project folder, then start the app again:'),
                    const SizedBox(height: 12),
                    const SelectableText(
                      'dart pub global activate flutterfire_cli\nflutterfire configure',
                      style: TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 16),
                    Text('Details: $error', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
