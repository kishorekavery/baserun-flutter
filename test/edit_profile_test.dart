import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/models/run_preferences.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/preferences_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';
import 'package:run_to_claim/features/profile/edit_profile_screen.dart';

import 'helpers/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;

  final save = find.byKey(const Key('save_profile'));

  void useProfile(Map<String, dynamic> overrides) {
    SessionService.instance.setUser(FullUserProfileResponse.fromJson(
        {...FakeBackend.profile, ...overrides}));
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    PreferencesService.instance.reset();
    backend = FakeBackend();
    ApiConfig.setTokenStore(InMemoryTokenStore('test_token'));
    SessionService.instance.configure(
      auth: AuthService(client: backend.apiClient()),
      users: UsersService(client: backend.apiClient()),
    );
    useProfile({});
  });

  /// Opens the screen on top of a page, so pops can be observed.
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => EditProfileScreen(
                  authService: AuthService(client: backend.apiClient()),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  bool saveEnabled(WidgetTester tester) =>
      tester.widget<TextButton>(save).onPressed != null;

  Future<void> typeUsername(WidgetTester tester, String value) async {
    await tester.enterText(find.byKey(const Key('username_field')), value);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  group('Dirty tracking', () {
    testWidgets('Save stays off until something changes, and undoing clears it',
        (tester) async {
      await open(tester);
      expect(saveEnabled(tester), isFalse);

      await tester.enterText(find.byKey(const Key('city_field')), 'Madurai');
      await tester.pump();
      expect(saveEnabled(tester), isTrue);

      await tester.enterText(
          find.byKey(const Key('city_field')), 'Chennai, India');
      await tester.pump();
      expect(saveEnabled(tester), isFalse);
    });

    testWidgets('sends only the changed field, then pops', (tester) async {
      await open(tester);
      await tester.ensureVisible(find.byTooltip('Electric Magenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Electric Magenta'));
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(backend.lastBody('PUT', '/users/identity'),
          {'territory_color': '#E91E63'});
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('leaving with no changes skips the dialog', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('leaving with changes asks first', (tester) async {
      await open(tester);
      await tester.enterText(find.byKey(const Key('city_field')), 'Madurai');
      await tester.pump();

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Madurai'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('discard_changes')));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(backend.requestsTo('PUT', '/users/identity'), isEmpty);
    });
  });

  group('Validation', () {
    testWidgets('a blank name is reported under the field', (tester) async {
      await open(tester);
      await tester.enterText(find.byKey(const Key('first_name_field')), '');
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('Enter your name.'), findsOneWidget);
      expect(backend.requestsTo('PUT', '/users/identity'), isEmpty);
    });

    testWidgets('a bio over the limit is rejected', (tester) async {
      await open(tester);
      await tester.enterText(find.byKey(const Key('bio_field')), 'x' * 151);
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('Keep your bio to 150 characters.'), findsOneWidget);
      expect(backend.requestsTo('PUT', '/users/identity'), isEmpty);
    });

    testWidgets('an older over-long bio doesn\'t block other edits',
        (tester) async {
      useProfile({'bio': 'y' * 160});
      await open(tester);
      await tester.enterText(find.byKey(const Key('city_field')), 'Madurai');
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(backend.lastBody('PUT', '/users/identity'), {'city': 'Madurai'});
    });

    testWidgets('an available username shows a tick', (tester) async {
      await open(tester);
      await typeUsername(tester, 'newrunner');
      expect(find.byKey(const Key('username_available')), findsOneWidget);
      expect(saveEnabled(tester), isTrue);
    });

    testWidgets('a taken username shows a cross and blocks Save',
        (tester) async {
      backend.on(
          'GET /auth/check-username',
          (r) => FakeBackend.json({
                'username': r.url.queryParameters['username'],
                'available': false,
                'message': 'Username is already taken',
              }));
      await open(tester);
      await typeUsername(tester, 'taken_name');

      expect(find.byKey(const Key('username_taken')), findsOneWidget);
      expect(find.text('Username is already taken'), findsOneWidget);
      expect(saveEnabled(tester), isFalse);
    });

    testWidgets('changing only the case of your username skips the check',
        (tester) async {
      useProfile({'username': 'ChennaiRunner'});
      await open(tester);
      await typeUsername(tester, 'chennairunner');
      expect(backend.requestsTo('GET', '/auth/check-username'), isEmpty);
    });

    testWidgets('a failed check doesn\'t block Save', (tester) async {
      backend.on('GET /auth/check-username',
          (_) => FakeBackend.json({'detail': 'boom'}, 500));
      await open(tester);
      await typeUsername(tester, 'newrunner');
      expect(saveEnabled(tester), isTrue);
    });

    testWidgets('a username the server rejects is shown on the field',
        (tester) async {
      backend.on(
          'PUT /users/identity',
          (_) =>
              FakeBackend.json({'detail': 'Username is already taken'}, 400));
      await open(tester);
      await typeUsername(tester, 'raced_name');
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Username is already taken'), findsOneWidget);
    });
  });

  testWidgets('a failed save keeps the edits so it can be retried',
      (tester) async {
    backend.on('PUT /users/identity',
        (_) => FakeBackend.json({'detail': 'Server exploded'}, 500));
    await open(tester);
    await tester.enterText(find.byKey(const Key('city_field')), 'Madurai');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Madurai'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(saveEnabled(tester), isTrue);
  });

  testWidgets('a load failure offers a retry', (tester) async {
    SessionService.instance.setUser(null);
    backend.on('GET /users/me', (_) => FakeBackend.json({'detail': 'x'}, 500));
    await open(tester);
    expect(find.text('Try again'), findsOneWidget);

    backend.on('GET /users/me', (_) => FakeBackend.json(FakeBackend.profile));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Basic info'.toUpperCase()), findsOneWidget);
  });

  group('Photo', () {
    testWidgets('the button opens the same sheet as the avatar',
        (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('change_photo')));
      await tester.pumpAndSettle();

      expect(find.text('Take photo'), findsOneWidget);
      expect(find.text('Choose from library'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing); // no photo yet
    });
  });

  group('Color', () {
    testWidgets('a custom hex is applied and saved', (tester) async {
      await open(tester);
      await tester.ensureVisible(find.byKey(const Key('color_swatch_row')));
      await tester.drag(
          find.byKey(const Key('color_swatch_row')), const Offset(-1200, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('custom_color')));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('custom_color_hex')), '12ab34');
      await tester.pump();
      await tester.tap(find.text('Use this color'));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(backend.lastBody('PUT', '/users/identity'),
          {'territory_color': '#12AB34'});
    });

    testWidgets('the custom picker can\'t be used to get a premium color',
        (tester) async {
      backend.on(
          'GET /api/v1/app/color-palette',
          (_) => FakeBackend.json({
                'colors': [
                  {'name': 'Cyan', 'hex': '#00E5FF', 'is_premium': false},
                  {'name': 'Blaze Gold', 'hex': '#FFD700', 'is_premium': true},
                ],
              }));
      await open(tester);
      await tester.ensureVisible(find.byKey(const Key('custom_color')));
      await tester.tap(find.byKey(const Key('custom_color')));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('custom_color_hex')), '#ffd700');
      await tester.pump();
      await tester.tap(find.text('Use this color'));
      await tester.pumpAndSettle();

      expect(find.text('Blaze Gold is a premium color.'), findsOneWidget);
    });
  });

  group('Preferences', () {
    testWidgets('save immediately, without touching Save', (tester) async {
      await open(tester);
      final unit = find.text('mi');
      await tester.ensureVisible(unit);
      await tester.tap(unit);
      await tester.pumpAndSettle();

      expect(PreferencesService.instance.value.unit, DistanceUnit.mi);
      expect(saveEnabled(tester), isFalse);
      expect(find.text('12 mi'), findsOneWidget);

      // Survives a restart.
      PreferencesService.instance.reset();
      await PreferencesService.instance.load();
      expect(PreferencesService.instance.value.unit, DistanceUnit.mi);
    });

    testWidgets('the weekly goal stops at zero', (tester) async {
      PreferencesService.instance.reset();
      await PreferencesService.instance
          .update(const RunPreferences(weeklyGoalKm: 5));
      await open(tester);
      final down = find.byTooltip('Decrease weekly goal');
      await tester.ensureVisible(down);
      await tester.tap(down);
      await tester.pumpAndSettle();

      expect(find.text('Off'), findsOneWidget);
      expect(
          tester
              .widget<IconButton>(
                  find.widgetWithIcon(IconButton, Icons.remove_circle_outline))
              .onPressed,
          isNull);
    });
  });

  testWidgets('account actions say they aren\'t available instead of failing',
      (tester) async {
    await open(tester);
    final delete = find.text('Delete Account');
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pump();

    expect(find.textContaining('isn\'t available yet'), findsOneWidget);
    expect(backend.requests.where((r) => r.method == 'DELETE'), isEmpty);
  });
}
