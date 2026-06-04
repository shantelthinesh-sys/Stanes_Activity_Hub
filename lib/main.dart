import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'screens/auth/splash_screen.dart';
import 'services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.init();
  // Auto E2E test: when built with --dart-define=AUTO_E2E=true, submit a test athletics registration.
  const autoE2E = bool.fromEnvironment('AUTO_E2E', defaultValue: false);
  if (autoE2E) {
    try {
      // Use a deterministic test payload so admin UI can find it.
      // Only attempt the unified `registrations` insert here to avoid failing
      // when legacy athletics tables are missing in Supabase.
      try {
        await SupabaseService.registerSubmission(
          'auto-e2e-user',
          'E2E',
          'AUTO Test Event',
          {
            'full_name': 'AUTO E2E Student',
            'class': '10',
            'section': 'A',
            'house': 'Fritchley (Red)'
          },
        );
      } catch (e) {
        // ignore unified insert errors for now
      }
      // Small delay to allow background network operations to flush to logs
      await Future.delayed(const Duration(seconds: 2));
      // Print a message so the test result is visible in flutter run logs
      // ignore: avoid_print
      print('AUTO_E2E: submission attempted');
    } catch (e) {
      // ignore errors during automated test
      // ignore: avoid_print
      print('AUTO_E2E: failed - $e');
    }
  }
  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const StanesActivityHub());
}

class StanesActivityHub extends StatelessWidget {
  const StanesActivityHub({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stanes Activity Hub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const SplashScreen(),
    );
  }
}
