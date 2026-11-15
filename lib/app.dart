import 'package:flutter/material.dart';

import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/features/auth/auth_screen.dart';
import 'package:run_to_claim/features/auth/profile_setup_screen.dart';
import 'package:run_to_claim/features/profile/edit_profile_screen.dart';
import 'package:run_to_claim/features/friends/friends_screen.dart';
import 'package:run_to_claim/features/notifications/notifications_screen.dart';
import 'package:run_to_claim/features/home/main_shell_screen.dart';
import 'package:run_to_claim/features/location/location_permission_screen.dart';
import 'package:run_to_claim/features/run/run_in_progress_screen.dart';
import 'package:run_to_claim/features/run/run_models.dart';
import 'package:run_to_claim/features/run/run_summary_screen.dart';
import 'package:run_to_claim/features/territory/territory_claimed_screen.dart';
import 'package:run_to_claim/features/territory/territory_details_screen.dart';
import 'package:run_to_claim/features/welcome/welcome_screen.dart';

class RunToClaimApp extends StatefulWidget {
  const RunToClaimApp({super.key});

  @override
  State<RunToClaimApp> createState() => _RunToClaimAppState();
}

class _RunToClaimAppState extends State<RunToClaimApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _handlingExpiry = false;

  @override
  void initState() {
    super.initState();
    ApiClient.onUnauthorized = _onSessionExpired;
  }

  @override
  void dispose() {
    if (ApiClient.onUnauthorized == _onSessionExpired) {
      ApiClient.onUnauthorized = null;
    }
    super.dispose();
  }

  Future<void> _onSessionExpired() async {
    if (_handlingExpiry || !SessionService.instance.shouldRedirectOnExpiry) {
      return;
    }
    _handlingExpiry = true;
    try {
      await SessionService.instance.expire();
      final nav = _navigatorKey.currentState;
      if (nav == null) return;
      nav.pushNamedAndRemoveUntil('/login', (_) => false);
      final ctx = _navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
          const SnackBar(
              content: Text('Your session expired. Please log in again.')),
        );
      }
    } finally {
      _handlingExpiry = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BASER',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/',
      onGenerateRoute: _onGenerateRoute,
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final map = args is Map<String, dynamic> ? args : const <String, dynamic>{};

    Widget page;
    switch (settings.name) {
      case '/':
      case '/welcome':
        page = const WelcomeScreen();
      case '/login':
        page = const AuthScreen(mode: AuthMode.login);
      case '/register':
        page = const AuthScreen(mode: AuthMode.register);
      case '/profile-setup':
        page = const ProfileSetupScreen();
      case '/identity':
        page = const EditProfileScreen();
      case '/location-permission':
        page = const LocationPermissionScreen();
      case '/home':
        page = const MainShellScreen(initialTab: 0);
      case '/notifications':
        page = const NotificationsScreen();
      case '/friends':
        page = FriendsScreen(
            initialTab: map['tab'] is int ? map['tab'] as int : 0);
      case '/profile':
        page = const MainShellScreen(initialTab: 3);
      case '/run-in-progress':
        page = args is RunStartArgs
            ? RunInProgressScreen(args: args)
            : const MainShellScreen();
      case '/run-summary':
        page = args is CompletedRun
            ? RunSummaryScreen(run: args)
            : const MainShellScreen();
      case '/territory-claimed':
        page = args is ClaimResult
            ? TerritoryClaimedScreen(result: args)
            : const MainShellScreen();
      case '/territory-detail':
        final id = map['territoryId'];
        page = id is int
            ? TerritoryDetailsScreen(territoryId: id)
            : const MainShellScreen();
      default:
        page = const WelcomeScreen();
    }
    return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
  }
}
