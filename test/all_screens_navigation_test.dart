import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/screens/auth_screen.dart';
import 'package:run_to_claim/screens/clubs_screen.dart';
import 'package:run_to_claim/screens/home_map_screen.dart';
import 'package:run_to_claim/screens/location_permission_screen.dart';
import 'package:run_to_claim/screens/main_shell_screen.dart';
import 'package:run_to_claim/screens/profile_screen.dart';
import 'package:run_to_claim/screens/profile_setup_screen.dart';
import 'package:run_to_claim/screens/run_in_progress_screen.dart';
import 'package:run_to_claim/screens/run_summary_screen.dart';
import 'package:run_to_claim/screens/territory_claimed_screen.dart';
import 'package:run_to_claim/screens/territory_details_screen.dart';
import 'package:run_to_claim/screens/welcome_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      home: child,
    );
  }

  group('All 12 Screens Render Tests', () {
    testWidgets('Screen 1: WelcomeScreen renders branding and Get Started button',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const WelcomeScreen()));
      await tester.pump();

      expect(find.text('RUN TO'), findsOneWidget);
      expect(find.text('CLAIM'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('Screen 2: Login renders identifier and password fields',
        (tester) async {
      await tester.pumpWidget(
          buildTestableWidget(const AuthScreen(mode: AuthMode.login)));
      await tester.pump();

      expect(find.text('Ready to move?'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsOneWidget);
    });

    testWidgets('Screen 3: Register renders username check and register fields',
        (tester) async {
      await tester.pumpWidget(
          buildTestableWidget(const AuthScreen(mode: AuthMode.register)));
      await tester.pump();

      expect(find.text('Create your account.'), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('Screen 4: ProfileSetupScreen renders identity swatches and Continue',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const ProfileSetupScreen()));
      await tester.pump();

      expect(find.text('Create your runner identity.'), findsOneWidget);
      expect(find.text('YOUR TERRITORY COLOR'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('Screen 5: LocationPermissionScreen renders checklist and enable button',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const LocationPermissionScreen()));
      await tester.pump();

      expect(find.text('Enable Location'), findsNWidgets(2));
      expect(find.text('Track your runs with GPS'), findsOneWidget);
      expect(find.text('Not Now'), findsOneWidget);
    });

    testWidgets('Screen 6: HomeMapScreen renders map and Start Run button',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const HomeMapScreen()));
      await tester.pump();

      expect(find.text('Run to Claim'), findsOneWidget);
      expect(find.text('Ready to Run?'), findsOneWidget);
      expect(find.text('Start Run'), findsOneWidget);
    });

    testWidgets('Screen 7: RunInProgressScreen renders HUD and Pause button',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const RunInProgressScreen()));
      await tester.pump();

      expect(find.text('Running'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Distance'), findsOneWidget);
    });

    testWidgets('Screen 8: RunSummaryScreen renders summary and Claim button',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const RunSummaryScreen()));
      await tester.pump();

      expect(find.text('Run Summary'), findsOneWidget);
      expect(find.text('Submit for Territory Claim'), findsOneWidget);
    });

    testWidgets('Screen 9: TerritoryClaimedScreen renders success and View on Map',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const TerritoryClaimedScreen()));
      await tester.pump();

      expect(find.text('Territory Claimed!'), findsOneWidget);
      expect(find.text('View on Map'), findsOneWidget);
    });

    testWidgets('Screen 10: TerritoryDetailsScreen renders owner info and action',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const TerritoryDetailsScreen()));
      await tester.pump();

      expect(find.text('Marina Beach (North)'), findsNWidgets(2));
      expect(find.text('Total Runs'), findsOneWidget);
    });

    testWidgets('Screen 11: ClubsScreen renders club card and leaderboard',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const ClubsScreen()));
      await tester.pump();

      expect(find.text('Clubs'), findsOneWidget);
      expect(find.text('My Club'), findsOneWidget);
    });

    testWidgets('Screen 12: ProfileScreen renders runner stats and action list',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Territories'), findsOneWidget);
      expect(find.text('My Territories'), findsOneWidget);
    });

    testWidgets('MainShellScreen renders bottom navigation bar and tabs',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(const MainShellScreen()));
      await tester.pump();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Clubs'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });
}
