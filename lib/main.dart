import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'screens/challenge_screen.dart';
import 'providers/app_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Load settings
  final prefs = await SharedPreferences.getInstance();
  final enabled = prefs.getBool('lock_enabled') ?? false;

  runApp(ProviderScope(
    overrides: [
      lockEnabledProvider.overrideWith((ref) => enabled),
    ],
    child: const EarTrainerApp(),
  ));
}

class EarTrainerApp extends ConsumerWidget {
  const EarTrainerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockEnabled = ref.watch(lockEnabledProvider);
    return MaterialApp(
      title: 'Ear Trainer',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      // Khi mở app: nếu lock enabled -> hiện challenge, không -> hiện home
      home: lockEnabled ? const ChallengeScreen() : const HomeScreen(),
    );
  }

  ThemeData _buildTheme() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0F0F1A),
    colorScheme: const ColorScheme.dark(
      primary:   Color(0xFFC9A84C),
      secondary: Color(0xFFE8C97A),
      surface:   Color(0xFF1A1A2E),
    ),
  );
}
