import 'package:flutter/material.dart';

import 'api/api_config.dart';
import 'app_theme.dart';
import 'models/app_models.dart';
import 'screens/auth_screen.dart';
import 'screens/location_permission_screen.dart';
import 'screens/main_shell_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/run_in_progress_screen.dart';
import 'screens/run_summary_screen.dart';
import 'screens/territory_claimed_screen.dart';
import 'screens/territory_details_screen.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.init();
  runApp(const RunToClaimApp());
}

class RunToClaimApp extends StatelessWidget {
  const RunToClaimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Run to Claim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/',
      routes: {
        '/': (_) => const WelcomeScreen(),
        '/welcome': (_) => const WelcomeScreen(),
        '/login': (_) => const AuthScreen(mode: AuthMode.login),
        '/register': (_) => const AuthScreen(mode: AuthMode.register),
        '/profile-setup': (_) => const ProfileSetupScreen(),
        '/identity': (_) => const ProfileSetupScreen(),
        '/location-permission': (_) => const LocationPermissionScreen(),
        '/home': (_) => const MainShellScreen(initialTab: 0),
        '/run-in-progress': (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, dynamic>?;
          return RunInProgressScreen(
              activityId: args?['activityId'] as String?);
        },
        '/run-summary': (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, dynamic>?;
          return RunSummaryScreen(
              summary: args?['summary'] as RunSummaryModel?);
        },
        '/territory-claimed': (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, dynamic>?;
          return TerritoryClaimedScreen(
              claimed: args?['claimed'] as TerritoryClaimedModel?);
        },
        '/territory-detail': (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, dynamic>?;
          return TerritoryDetailsScreen(
            territoryId: (args?['territoryId'] as int?) ?? 1,
          );
        },
        '/clubs': (_) => const MainShellScreen(initialTab: 1),
        '/profile': (_) => const MainShellScreen(initialTab: 4),
      },
    );
  }
}
